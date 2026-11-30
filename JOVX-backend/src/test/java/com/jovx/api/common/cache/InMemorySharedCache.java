package com.jovx.api.common.cache;

import java.time.Duration;
import java.util.HashMap;
import java.util.Map;
import java.util.Optional;
import java.util.OptionalLong;

/** A test stand-in with the contract of {@link SharedCache}: generations, conditional writes, fail-open. */
public final class InMemorySharedCache implements SharedCache {
  public final Map<String, String> values = new HashMap<>();
  public final Map<String, Long> generations = new HashMap<>();
  public final Map<String, Duration> ttls = new HashMap<>();
  /** false = Redis does not answer. */
  public volatile boolean answers = true;
  public volatile int reads, writes, invalidations;

  @Override
  public synchronized Optional<String> get(String name) {
    reads++;
    return answers ? Optional.ofNullable(values.get(name)) : Optional.empty();
  }

  @Override
  public synchronized OptionalLong generation(String name) {
    return answers ? OptionalLong.of(generations.getOrDefault(name, 0L)) : OptionalLong.empty();
  }

  @Override
  public synchronized void putIfGeneration(String name, long generation, String value, Duration ttl) {
    if (!answers || generations.getOrDefault(name, 0L) != generation) return;
    writes++;
    values.put(name, value);
    ttls.put(name, ttl);
  }

  @Override
  public synchronized void invalidate(String name) {
    invalidations++;
    generations.merge(name, 1L, Long::sum);
    values.remove(name);
  }
}
