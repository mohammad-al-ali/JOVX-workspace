package com.jovx.api.common.cache;

import io.lettuce.core.ClientOptions;
import io.lettuce.core.RedisClient;
import io.lettuce.core.RedisURI;
import io.lettuce.core.ScriptOutputType;
import io.lettuce.core.SocketOptions;
import io.lettuce.core.api.StatefulRedisConnection;
import io.lettuce.core.api.sync.RedisCommands;
import io.lettuce.core.codec.StringCodec;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.OptionalLong;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;
import java.util.function.Function;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * {@link SharedCache} on Redis (Lettuce, one shared connection).
 *
 * <ul>
 *   <li>Keys: {@code jovx:{name}:data} and {@code jovx:{name}:gen}. The braces keep both on one cluster slot.
 *   <li>The connection is opened in the background, never on a request thread: until it is there the cache
 *       counts as not answering, so a wrong address or a Redis that is down costs a request nothing.
 *   <li>Commands have a short timeout and are rejected at once while disconnected.
 *   <li>After a failure Redis is left alone for a short pause instead of being tried on every request.
 *   <li>An invalidation that could not be sent is remembered by this instance: the entry is not read here
 *       until it went through. Other instances do not know about it, and a restart forgets it; then the
 *       entry's expiry is the limit.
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
  private final RedisURI uri;
  private final Clock clock;
  /** Per entry: the number of the latest invalidation Redis has not confirmed yet. */
  private final ConcurrentHashMap<String, Long> owedInvalidations = new ConcurrentHashMap<>();
  private final AtomicLong invalidationNumbers = new AtomicLong();
  private CompletableFuture<StatefulRedisConnection<String, String>> connecting; // guarded by this
  private volatile Instant pausedUntil = Instant.MIN;

  /** @throws IllegalArgumentException when the URL is not a redis:// or rediss:// URL (the message may quote it) */
  public RedisSharedCache(String url, Clock clock) {
    uri = RedisURI.create(url); // the password is part of the URL
    uri.setTimeout(COMMAND_TIMEOUT);
    client = RedisClient.create();
    client.setOptions(ClientOptions.builder().autoReconnect(true)
        .disconnectedBehavior(ClientOptions.DisconnectedBehavior.REJECT_COMMANDS)
        .socketOptions(SocketOptions.builder().connectTimeout(CONNECT_TIMEOUT).build()).build());
    this.clock = clock;
  }

  @Override
  public Optional<String> get(String name) {
    if (!settled(name)) return Optional.empty();
    return Optional.ofNullable(run(redis -> redis.get(data(name))));
  }

  @Override
  public OptionalLong generation(String name) {
    if (!settled(name)) return OptionalLong.empty();
    String value = run(redis -> Optional.ofNullable(redis.get(gen(name))).orElse("0"));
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
        Long.toString(generation), value, Long.toString(ttl.toMillis())));
  }

  /**
   * Sent without waiting for the answer, and also during the pause: the caller has just committed and must
   * not be held, and the other instances should stop reading the entry as soon as Redis can be told.
   */
  @Override
  public void invalidate(String name) {
    long number = invalidationNumbers.incrementAndGet();
    owedInvalidations.put(name, number); // owed until Redis confirms it
    try {
      var connection = connection();
      if (connection == null) return;
      connection.async().eval(INVALIDATE, ScriptOutputType.INTEGER, new String[] {gen(name), data(name)})
          .whenComplete((done, error) -> {
            if (error == null) owedInvalidations.remove(name, number);
            else failed(error);
          });
    } catch (RuntimeException e) {
      failed(e);
    }
  }

  /**
   * True when no invalidation of the entry is owed, sending the owed one first if Redis answers. A read that
   * arrives while the first send is still on its way sends it again; a repeated invalidation is harmless.
   */
  private boolean settled(String name) {
    Long owed = owedInvalidations.get(name);
    if (owed == null) return true;
    Object done = run(redis -> redis.eval(INVALIDATE, ScriptOutputType.INTEGER, new String[] {gen(name), data(name)}));
    // Only this debt is cleared: a newer invalidation that failed meanwhile stays owed.
    return done != null && (owedInvalidations.remove(name, owed) || !owedInvalidations.containsKey(name));
  }

  /** The command's result; null when Redis is paused, not connected yet or did not answer. */
  private <T> T run(Function<RedisCommands<String, String>, T> command) {
    if (clock.instant().isBefore(pausedUntil)) return null;
    try {
      var connection = connection();
      return connection == null ? null : command.apply(connection.sync());
    } catch (RuntimeException e) {
      failed(e);
      return null;
    }
  }

  /** The open connection, or null while it is being opened in the background. Never blocks. */
  private synchronized StatefulRedisConnection<String, String> connection() {
    if (connecting == null) {
      // Started on its own thread: even resolving the host name must not run on a request thread.
      connecting = CompletableFuture
          .supplyAsync(() -> client.connectAsync(StringCodec.UTF8, uri).toCompletableFuture(), RedisSharedCache::background)
          .thenCompose(opening -> opening);
      connecting.whenComplete((opened, error) -> {
        if (error != null) failed(error);
      });
    }
    if (!connecting.isDone()) return null;
    if (connecting.isCompletedExceptionally()) {
      connecting = null; // tried again after the pause
      return null;
    }
    return connecting.getNow(null);
  }

  private void failed(Throwable error) {
    Instant now = clock.instant();
    if (!now.isBefore(pausedUntil)) // Lettuce messages name the host and port, never the password
      log.warn("Redis did not answer; working without the shared cache for {} s: {}", PAUSE_AFTER_FAILURE.toSeconds(), error.toString());
    pausedUntil = now.plus(PAUSE_AFTER_FAILURE);
  }

  private static void background(Runnable work) {
    var thread = new Thread(work, "jovx-redis-connect");
    thread.setDaemon(true);
    thread.start();
  }

  static String data(String name) { return "jovx:{" + name + "}:data"; }

  static String gen(String name) { return "jovx:{" + name + "}:gen"; }

  @Override
  public void close() {
    client.shutdown();
  }
}
