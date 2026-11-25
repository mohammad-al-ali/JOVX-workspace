package com.jovx.api.membership.service;

import com.jovx.api.common.storage.UploadsInProgress;
import java.time.Duration;
import java.time.Instant;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Keeps one member from monopolising the shared image processor: one upload at a time per account, and a
 * count of the files that could not be processed. Held in memory, so it is per server instance and starts
 * empty after a restart; successful uploads are limited through the database.
 */
final class AvatarUploadGuard {
  private final UploadsInProgress uploading = new UploadsInProgress();
  /** Times of recent failures per account, oldest first; accounts without any have no entry. */
  private final Map<UUID, List<Instant>> failures = new ConcurrentHashMap<>();

  /** False while another upload of this account is running; every true must be followed by {@link #finish}. */
  boolean tryStart(UUID member) {
    return uploading.tryStart(member);
  }

  void finish(UUID member) {
    uploading.finish(member);
  }

  void recordFailure(UUID member, Instant at) {
    failures.compute(member, (id, earlier) -> {
      var times = earlier == null ? new ArrayList<Instant>() : new ArrayList<>(earlier);
      times.add(at);
      return List.copyOf(times);
    });
  }

  /** Failures after {@code since}; older ones are forgotten. */
  int failuresSince(UUID member, Instant since) {
    var recent = failures.computeIfPresent(member, (id, times) -> {
      var kept = times.stream().filter(t -> t.isAfter(since)).toList();
      return kept.isEmpty() ? null : kept;
    });
    return recent == null ? 0 : recent.size();
  }
}
