package com.jovx.api.mediacleanup.model;

import java.time.Duration;

/** Waiting time before the next try. Removal is never given up: the object may be personal data. */
public final class Backoff {
  private Backoff() {}

  public static final Duration MAX = Duration.ofHours(6);

  /** 2, 4, 8 ... minutes after the first, second, third failure, at most {@link #MAX}. */
  public static Duration after(int attempts) {
    var wait = Duration.ofMinutes(1L << Math.min(Math.max(attempts, 1), 20));
    return wait.compareTo(MAX) > 0 ? MAX : wait;
  }
}
