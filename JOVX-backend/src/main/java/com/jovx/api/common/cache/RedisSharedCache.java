package com.jovx.api.common.cache;

import io.lettuce.core.ClientOptions;
import io.lettuce.core.RedisClient;
import io.lettuce.core.RedisURI;
import io.lettuce.core.ScriptOutputType;
import io.lettuce.core.SocketOptions;
import io.lettuce.core.api.StatefulRedisConnection;
import io.lettuce.core.api.sync.RedisCommands;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.OptionalLong;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Function;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * {@link SharedCache} on Redis (Lettuce, one shared connection).
 *
 * <ul>
 *   <li>Keys: {@code jovx:{name}:data} and {@code jovx:{name}:gen}. The braces keep both on one cluster slot.
 *   <li>Short timeouts, and commands are rejected at once while disconnected, so Redis never holds a request.
 *   <li>After a failure Redis is left alone for a short pause instead of being tried on every request.
 *   <li>An invalidation that could not be sent is remembered: the entry is not read here until it went through.
 *   <li>The connection is opened on first use, so the server starts when Redis is down.
 * </ul>
 */
public final class RedisSharedCache implements SharedCache, AutoCloseable {
  static final Duration COMMAND_TIMEOUT = Duration.ofMillis(500), CONNECT_TIMEOUT = Duration.ofSeconds(1),
      PAUSE_AFTER_FAILURE = Duration.ofSeconds(30);
  /** KEYS: gen, data. ARGV: expected generation, value, ttl in milliseconds. */
  static final String PUT_IF_GENERATION =
      "if (redis.call('GET',KEYS[1]) or '0')==ARGV[1] then redis.call('SET',KEYS[2],ARGV[2],'PX',ARGV[3]) return 1 end return 0";
  /** KEYS: gen, data. Raising the generation and dropping the value happen together. */
  static final String INVALIDATE = "redis.call('INCR',KEYS[1]) redis.call('DEL',KEYS[2]) return 1";
  private static final Logger log = LoggerFactory.getLogger(RedisSharedCache.class);

  private final RedisClient client;
  private final Clock clock;
  private final Set<String> owedInvalidations = ConcurrentHashMap.newKeySet();
  private volatile StatefulRedisConnection<String, String> connection;
  private volatile Instant pausedUntil = Instant.MIN;

  public RedisSharedCache(String url, Clock clock) {
    var uri = RedisURI.create(url); // redis:// or rediss:// (TLS); the password is part of the URL
    uri.setTimeout(COMMAND_TIMEOUT);
    client = RedisClient.create(uri);
    client.setOptions(ClientOptions.builder().autoReconnect(true)
        .disconnectedBehavior(ClientOptions.DisconnectedBehavior.REJECT_COMMANDS)
        .socketOptions(SocketOptions.builder().connectTimeout(CONNECT_TIMEOUT).build()).build());
    this.clock = clock;
  }

  @Override
  public Optional<String> get(String name) {
    if (owedInvalidations.contains(name) && !sendInvalidation(name, false)) return Optional.empty();
    return Optional.ofNullable(run(redis -> redis.get(data(name)), null));
  }

  @Override
  public OptionalLong generation(String name) {
    if (owedInvalidations.contains(name) && !sendInvalidation(name, false)) return OptionalLong.empty();
    String value = run(redis -> Optional.ofNullable(redis.get(gen(name))).orElse("0"), null);
    try {
      return value == null ? OptionalLong.empty() : OptionalLong.of(Long.parseLong(value));
    } catch (NumberFormatException e) {
      return OptionalLong.empty();
    }
  }

  @Override
  public void putIfGeneration(String name, long generation, String value, Duration ttl) {
    if (ttl.toMillis() <= 0) return;
    run(redis -> redis.eval(PUT_IF_GENERATION, ScriptOutputType.INTEGER, new String[] {gen(name), data(name)},
        Long.toString(generation), value, Long.toString(ttl.toMillis())), null);
  }

  @Override
  public void invalidate(String name) {
    owedInvalidations.add(name); // owed until Redis confirmed it, also when it fails right now
    sendInvalidation(name, true);
  }

  /** now: a fresh change is sent even during the pause; a repeat from a read waits for the pause to end. */
  private boolean sendInvalidation(String name, boolean now) {
    Function<RedisCommands<String, String>, Object> script =
        redis -> redis.eval(INVALIDATE, ScriptOutputType.INTEGER, new String[] {gen(name), data(name)});
    Object done = now ? attempt(script, null) : run(script, null);
    if (done != null) owedInvalidations.remove(name);
    return done != null;
  }

  private <T> T run(Function<RedisCommands<String, String>, T> command, T whenUnavailable) {
    return clock.instant().isBefore(pausedUntil) ? whenUnavailable : attempt(command, whenUnavailable);
  }

  private <T> T attempt(Function<RedisCommands<String, String>, T> command, T whenUnavailable) {
    try {
      return command.apply(connection().sync());
    } catch (RuntimeException e) {
      if (!clock.instant().isBefore(pausedUntil))
        log.warn("Redis did not answer; working without the shared cache for {} s: {}", PAUSE_AFTER_FAILURE.toSeconds(), e.toString());
      pausedUntil = clock.instant().plus(PAUSE_AFTER_FAILURE);
      return whenUnavailable;
    }
  }

  private StatefulRedisConnection<String, String> connection() {
    var open = connection;
    if (open != null) return open;
    synchronized (this) {
      if (connection == null) connection = client.connect();
      return connection;
    }
  }

  static String data(String name) { return "jovx:{" + name + "}:data"; }

  static String gen(String name) { return "jovx:{" + name + "}:gen"; }

  @Override
  public void close() {
    client.shutdown();
  }
}
