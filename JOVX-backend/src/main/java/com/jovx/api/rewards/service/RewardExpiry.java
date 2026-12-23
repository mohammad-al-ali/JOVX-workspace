package com.jovx.api.rewards.service;

import com.jovx.api.rewards.model.RewardModels.Reservation;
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
 * batches of {@link #BATCH} read by keyset, so a batch of reservations that keep failing is passed over and the later
 * due ones are still reached in the same run. Delivery refuses a reservation past its deadline whether or not this job
 * has run. Lock order (see {@code RewardsRepository}): the member's locks, then the reservation, then the product.
 */
@Service
@Profile("local-postgres")
public class RewardExpiry {
  static final int BATCH = 100;
  private static final Logger LOG = LoggerFactory.getLogger(RewardExpiry.class);
  private final RewardsRepository repository;
  private final RewardMemberLocks locks;
  private final RewardEvents events;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final boolean enabled;

  public RewardExpiry(RewardsRepository repository, RewardMemberLocks locks, RewardEvents events,
      @Qualifier("rewardsTransactions") TransactionTemplate tx, Clock clock,
      @Value("${jovx.rewards.expiry-enabled:true}") boolean enabled) {
    this.repository = repository;
    this.locks = locks;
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

  /**
   * Expires every reservation due when the run starts, one batch at a time. Each batch starts after the last row of
   * the previous one (soonest deadline first), whether its rows were expired, closed meanwhile or failed, so the run
   * always ends and no run is held up by rows that fail. Returns how many were expired.
   */
  public int run() {
    var now = clock.instant();
    int expired = 0;
    Reservation after = null;
    while (true) {
      var due = repository.expired(now, after, BATCH);
      for (var r : due) {
        try {
          if (Boolean.TRUE.equals(expire(r))) expired++;
        } catch (RuntimeException e) {
          LOG.warn("Could not expire reward reservation {}", r.id(), e);
        }
      }
      if (due.size() < BATCH) return expired;
      after = due.get(due.size() - 1);
    }
  }

  private Boolean expire(Reservation due) {
    return tx.execute(s -> {
      var now = clock.instant();
      // The member first: a member who is erased has no READY reservation left (the erasure closed them).
      if (!locks.hold(due.memberAccount())) return false;
      // Read again under the lock: a delivery or a cancellation may have closed it since the list was read.
      var r = repository.lockReservation(due.id()).orElse(null);
      if (r == null || r.status() != Status.READY || !r.pastDeadline(now)) return false;
      repository.lockProduct(r.productId());
      repository.returnPiece(r.productId(), now);
      repository.markExpired(r.id(), now);
      events.expired(repository.reservation(r.id()).orElseThrow(), now);
      return true;
    });
  }
}
