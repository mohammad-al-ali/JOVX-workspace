package com.jovx.api.common.cache;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Clock;
import java.time.Duration;
import java.util.Optional;
import org.junit.jupiter.api.Test;

/**
 * What can be checked without a Redis server: an unreachable Redis never becomes an error, and the key
 * names. The commands and the two scripts themselves have not run against Redis here.
 */
class RedisSharedCacheTest {
  @Test
  void anUnreachableRedisIsAMissAndNeverAnError() {
    try (var cache = new RedisSharedCache("redis://127.0.0.1:1", Clock.systemUTC())) {
      assertEquals(Optional.empty(), cache.get("catalog:top-discounts:v1"));
      assertTrue(cache.generation("catalog:top-discounts:v1").isEmpty(), "no generation: the caller does not store");
      assertDoesNotThrow(() -> cache.putIfGeneration("catalog:top-discounts:v1", 0, "{}", Duration.ofHours(1)));
      assertDoesNotThrow(() -> cache.invalidate("catalog:top-discounts:v1"));
      assertEquals(Optional.empty(), cache.get("catalog:top-discounts:v1"), "an invalidation is still owed");
    }
  }

  @Test
  void bothKeysOfAnEntryShareOneClusterSlot() {
    assertEquals("jovx:{catalog:top-discounts:v1}:data", RedisSharedCache.data("catalog:top-discounts:v1"));
    assertEquals("jovx:{catalog:top-discounts:v1}:gen", RedisSharedCache.gen("catalog:top-discounts:v1"));
  }

  @Test
  void withoutAnAddressTheCacheIsOff() {
    var off = new SharedCacheConfiguration().sharedCache("  ", Clock.systemUTC());
    assertInstanceOf(SharedCache.Off.class, off);
    assertEquals(Optional.empty(), off.get("x"));
    assertTrue(off.generation("x").isEmpty());
  }
}
