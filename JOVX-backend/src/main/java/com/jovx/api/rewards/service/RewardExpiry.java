package com.jovx.api.rewards.service;

import com.jovx.api.rewards.model.RewardModels.Status;
import com.jovx.api.rewards.repository.RewardsRepository;
import java.time.Clock;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Every ten minutes: reservations whose last day has ended (Damascus) become EXPIRED, the piece returns to the
 * product's stock automatically, the points are NOT returned, and the member is told. Each reservation is its own
 * transaction (a failure is logged and the next one still runs; the failed one is picked again by the next run), in
 * batches of {@link #BATCH}. Delivery refuses a reservation past its deadline whether or not this job has run.
 * Lock order: reservation, then product.
 */
@Service
@Profile("local-postgres")
public class RewardExpiry {
  static final int BATCH = 100;
  private static final Logger LOG = LoggerFactory.getLogger(RewardExpiry.class);
  private final RewardsRepository repository;
  private final RewardEvents events;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final boolean enabled;

  public RewardExpiry(RewardsRepository repository, RewardEvents events,
      @Qualifier("rewardsTransactions") TransactionTemplate tx, Clock clock,
      @Value("${jovx.rewards.expiry-enabled:true}") boolean enabled) {
    this.repository = repository;
    this.events = events;
    this.tx = tx;
    this.clock = clock;
    this.enabled = enabled;
  }

  @Scheduled(cron = "0 */10 * * * *", zone = "Asia/Damascus")
  void scheduled() {
    if (!enabled) return;
    try {
      run();
    } catch (RuntimeException e) {
      LOG.warn("Reward expiry run failed; it runs again in ten minutes", e);
    }
  }

  /** Expires every due reservation (one batch at a time). Returns how many were expired. */
  public int run() {
    int expired = 0;
    while (true) {
      var due = repository.expiredIds(clock.instant(), BATCH);
      if (due.isEmpty()) return expired;
      int done = 0;
      for (var id : due) {
        try {
          if (Boolean.TRUE.equals(expire(id))) done++;
        } catch (RuntimeException e) {
          LOG.warn("Could not expire reward reservation {}", id, e);
        }
      }
      expired += done;
      // A batch that expired nothing (every item failed or was closed meanwhile) would repeat forever.
      if (done == 0 || due.size() < BATCH) return expired;
    }
  }

  private Boolean expire(java.util.UUID id) {
    return tx.execute(s -> {
      var now = clock.instant();
      // Read again under the lock: a delivery or a cancellation may have closed it since the list was read.
      var r = repository.lockReservation(id).orElse(null);
      if (r == null || r.status() != Status.READY || !r.pastDeadline(now)) return false;
      repository.lockProduct(r.productId());
      repository.returnPiece(r.productId(), now);
      repository.markExpired(id, now);
      events.expired(repository.reservation(id).orElseThrow(), now);
      return true;
    });
  }
}
