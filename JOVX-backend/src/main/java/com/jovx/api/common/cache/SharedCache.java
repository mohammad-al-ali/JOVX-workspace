package com.jovx.api.common.cache;

import java.time.Duration;
import java.util.Optional;
import java.util.OptionalLong;

/**
 * A cache shared by every instance of the server (Redis), for answers that are costly to compute and
 * change rarely. It is an optimisation only: every method fails open, so a missing or unreachable cache
 * means "compute it again", never an error for the caller.
 *
 * <p>Each named entry has a generation that {@link #invalidate} raises. A writer reads the generation
 * BEFORE reading the database and stores with {@link #putIfGeneration}; if something was invalidated in
 * between, the write is dropped, so an answer computed from old data does not outlive the change. The
 * one exception: an invalidation that could not reach the cache. The instance that owes it stops reading
 * the entry, but other instances keep it until it expires, so every entry needs an expiry.
 */
public interface SharedCache {
  /** The stored value, or empty when there is none, the cache is off or it does not answer. */
  Optional<String> get(String name);

  /** The entry's current generation; empty when the cache is off or does not answer (then do not store). */
  OptionalLong generation(String name);

  /** Stores the value for at most {@code ttl}, unless the entry was invalidated since {@code generation} was read. */
  void putIfGeneration(String name, long generation, String value, Duration ttl);

  /**
   * Drops the value for every instance. Call it only after the change is committed. If the cache does not
   * answer, the entry stays unreadable for this instance until the invalidation went through.
   */
  void invalidate(String name);

  /** No cache configured: every read is a miss and nothing is stored. */
  final class Off implements SharedCache {
    public Optional<String> get(String name) { return Optional.empty(); }
    public OptionalLong generation(String name) { return OptionalLong.empty(); }
    public void putIfGeneration(String name, long generation, String value, Duration ttl) { }
    public void invalidate(String name) { }
  }
}
