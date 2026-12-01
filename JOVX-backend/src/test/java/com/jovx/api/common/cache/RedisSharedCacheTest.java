package com.jovx.api.common.cache;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.OptionalLong;
import java.util.function.BooleanSupplier;
import org.junit.jupiter.api.Test;

/**
 * The cache against {@link FakeRedis}, a stand-in that answers the commands by their meaning. This proves
 * how the cache behaves around Redis; the scripts themselves have never run on a real Redis server.
 */
class RedisSharedCacheTest {
  static final String NAME = "catalog:top-discounts:v1";

  /** A clock the test moves by hand, to end the pause after a failure. */
  static final class Hands extends Clock {
    volatile Instant now = Instant.parse("2026-11-30T09:00:00Z");
    @Override public Instant instant() { return now; }
    @Override public ZoneId getZone() { return ZoneOffset.UTC; }
    @Override public Clock withZone(ZoneId zone) { return this; }
  }

  static void eventually(BooleanSupplier condition, String what) throws InterruptedException {
    for (int i = 0; i < 500 && !condition.getAsBoolean(); i++) Thread.sleep(10);
    assertTrue(condition.getAsBoolean(), what);
  }

  /** The first calls only start the background connection; wait until it is there. */
  static void connected(RedisSharedCache cache) throws InterruptedException {
    eventually(() -> cache.generation("warm-up").isPresent(), "connected to the stand-in");
  }

  @Test
  void aValueIsStoredReadAndDroppedAndAWriteOlderThanAnInvalidationIsRefused() throws Exception {
    try (var redis = new FakeRedis(); var cache = new RedisSharedCache(redis.url(), new Hands())) {
      connected(cache);
      assertEquals(Optional.empty(), cache.get(NAME));
      assertEquals(OptionalLong.of(0), cache.generation(NAME), "a missing generation counts as 0");

      cache.putIfGeneration(NAME, 0, "{\"day\":1}", Duration.ofHours(1));
      assertEquals(Optional.of("{\"day\":1}"), cache.get(NAME));
      assertEquals("{\"day\":1}", redis.data.get("jovx:{" + NAME + "}:data"));

      cache.invalidate(NAME);
      eventually(() -> redis.count("INVALIDATE") == 1, "the invalidation reached Redis");
      assertEquals(Optional.empty(), cache.get(NAME));
      assertEquals(OptionalLong.of(1), cache.generation(NAME));

      cache.putIfGeneration(NAME, 0, "{\"day\":0}", Duration.ofHours(1)); // loaded before the invalidation
      assertEquals(Optional.empty(), cache.get(NAME), "the old data is not stored");
      assertEquals(1, redis.count("PUT dropped"));
      cache.putIfGeneration(NAME, 1, "{\"day\":2}", Duration.ofHours(1));
      assertEquals(Optional.of("{\"day\":2}"), cache.get(NAME));
    }
  }

  @Test
  void anInvalidationRedisDidNotConfirmKeepsTheEntryUnreadHereUntilItWentThrough() throws Exception {
    var clock = new Hands();
    try (var redis = new FakeRedis(); var cache = new RedisSharedCache(redis.url(), clock)) {
      connected(cache);
      cache.putIfGeneration(NAME, 0, "old", Duration.ofHours(1));
      redis.silent = true; // Redis stops answering

      long started = System.nanoTime();
      cache.invalidate(NAME);
      assertTrue((System.nanoTime() - started) / 1_000_000 < 400, "the committing request is not held");
      assertEquals(Optional.empty(), cache.get(NAME), "owed: 'old' is not served here (this read waits out the timeout)");
      assertTrue(cache.generation(NAME).isEmpty(), "and nothing may be stored meanwhile");
      assertEquals("old", redis.data.get("jovx:{" + NAME + "}:data"), "Redis itself still has it");

      redis.silent = false; // Redis answers again, late; the pause after the failure still runs
      eventually(() -> redis.count("INVALIDATE") >= 1, "the invalidation Redis had not answered goes through");
      assertNull(redis.data.get("jovx:{" + NAME + "}:data"), "'old' is gone for everyone");
      started = System.nanoTime();
      assertEquals(Optional.empty(), cache.get(NAME));
      assertTrue((System.nanoTime() - started) / 1_000_000 < 400, "during the pause Redis is not tried");

      clock.now = clock.now.plus(RedisSharedCache.PAUSE_AFTER_FAILURE);
      eventually(() -> cache.generation(NAME).isPresent(), "after the pause the cache is used again");
      assertTrue(cache.generation(NAME).getAsLong() >= 1, "with the raised generation");
      assertEquals(Optional.empty(), cache.get(NAME));
    }
  }

  @Test
  void aNewInvalidationIsSentAtOnceEvenDuringThePause() throws Exception {
    var clock = new Hands();
    try (var redis = new FakeRedis(); var cache = new RedisSharedCache(redis.url(), clock)) {
      connected(cache);
      redis.silent = true;
      assertEquals(Optional.empty(), cache.get(NAME)); // times out: the pause starts
      redis.silent = false;

      cache.putIfGeneration(NAME, 0, "ignored", Duration.ofHours(1));
      assertEquals(0, redis.count("PUT stored"), "reads and writes wait for the pause to end");
      cache.invalidate(NAME);
      eventually(() -> redis.count("INVALIDATE") == 1, "but a change is announced to the other instances at once");
    }
  }

  @Test
  void anUnreachableRedisIsAMissAndNeverAnErrorAndNoCallWaitsForTheConnection() {
    try (var cache = new RedisSharedCache("redis://no-such-host.invalid:6379", Clock.systemUTC())) {
      long started = System.nanoTime();
      assertEquals(Optional.empty(), cache.get(NAME));
      assertTrue(cache.generation(NAME).isEmpty(), "no generation: the caller does not store");
      assertDoesNotThrow(() -> cache.putIfGeneration(NAME, 0, "{}", Duration.ofHours(1)));
      assertDoesNotThrow(() -> cache.invalidate(NAME));
      assertEquals(Optional.empty(), cache.get(NAME));
      long millis = (System.nanoTime() - started) / 1_000_000;
      assertTrue(millis < 1000, "connecting happens in the background, no call waits for it: " + millis + " ms");
    }
  }

  @Test
  void bothKeysOfAnEntryShareOneClusterSlot() {
    assertEquals("jovx:{catalog:top-discounts:v1}:data", RedisSharedCache.data(NAME));
    assertEquals("jovx:{catalog:top-discounts:v1}:gen", RedisSharedCache.gen(NAME));
  }

  @Test
  void withoutAnAddressOrWithABadOneTheCacheIsOff() {
    var off = new SharedCacheConfiguration().sharedCache("  ", Clock.systemUTC());
    assertInstanceOf(SharedCache.Off.class, off);
    assertInstanceOf(SharedCache.Off.class, new SharedCacheConfiguration().sharedCache("red-abc:6379", Clock.systemUTC()),
        "a bad address switches the cache off instead of stopping the server");
    assertInstanceOf(SharedCache.Off.class,
        new SharedCacheConfiguration().sharedCache("redis://default:S3cret Pw@host:6379", Clock.systemUTC()));
    assertEquals(Optional.empty(), off.get("x"));
    assertTrue(off.generation("x").isEmpty());
  }
}
