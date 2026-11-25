package com.jovx.api.mediacleanup.service;

import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.mediacleanup.model.Backoff;
import com.jovx.api.mediacleanup.repository.PendingDeletionRepository;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Removes recorded objects. Storage is never called inside a transaction. A removal that runs twice is
 * harmless, so a lost database write only costs another try.
 */
@Service
@Profile("local-postgres")
public class ObjectDeletionService implements ObjectDeletions {
  static final int BATCH = 20;
  /** How long a run keeps the rows it took before another run may take them. */
  static final Duration LEASE = Duration.ofMinutes(10);
  private static final Logger LOG = LoggerFactory.getLogger(ObjectDeletionService.class);

  private final PendingDeletionRepository repository;
  private final ImageStore images;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final boolean enabled;

  public ObjectDeletionService(PendingDeletionRepository repository, ImageStore images,
      @Qualifier("mediaCleanupTransactions") TransactionTemplate tx, Clock clock,
      @Value("${jovx.storage.cleanup-enabled:true}") boolean enabled) {
    this.repository = repository; this.images = images; this.tx = tx; this.clock = clock; this.enabled = enabled;
  }

  public void schedule(String key, Instant now) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("A removal is scheduled inside the transaction that stops using the object");
    repository.add(key, now);
  }

  public void deleteNow(String key) {
    // Without storage settings the object cannot be reached: it stays pending.
    attempt(key, 0, images.configured());
  }

  @Scheduled(fixedDelayString = "${jovx.storage.cleanup-interval:5m}", initialDelayString = "60s")
  void scheduled() {
    if (enabled) run();
  }

  /** One batch of due removals; returns how many objects were removed. */
  public int run() {
    if (!images.configured()) return 0;
    var due = tx.execute(s -> {
      Instant now = clock.instant();
      return repository.claimDue(now, now.plus(LEASE), BATCH);
    });
    int removed = 0;
    for (var claimed : due) if (attempt(claimed.key(), claimed.attempts(), true)) removed++;
    return removed;
  }

  private boolean attempt(String key, int earlierAttempts, boolean reachable) {
    boolean removed = false;
    if (reachable) {
      try {
        images.delete(key);
        removed = true;
      } catch (RuntimeException e) {
        LOG.warn("Could not delete stored object {}; it will be tried again", key, e);
      }
    }
    try {
      if (removed) repository.remove(key);
      else {
        Instant now = clock.instant();
        int attempts = earlierAttempts + 1;
        repository.failed(key, attempts, now.plus(Backoff.after(attempts)), now);
      }
    } catch (RuntimeException e) {
      LOG.warn("Could not record the removal state of stored object {}", key, e);
    }
    return removed;
  }
}
