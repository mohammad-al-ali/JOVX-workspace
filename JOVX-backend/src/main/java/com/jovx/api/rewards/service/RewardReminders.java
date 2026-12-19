package com.jovx.api.rewards.service;

import com.jovx.api.rewards.model.RewardModels.Reservation;
import com.jovx.api.rewards.model.RewardRules;
import com.jovx.api.rewards.repository.RewardsRepository;
import java.time.Clock;
import java.time.LocalDate;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * One reminder per reservation, three days before its last day (owner decision 2026-12-18): from that Damascus day on,
 * a still READY reservation that was not reminded yet is reminded once. Like the membership reminders it runs every hour
 * from 10:00 to 20:00 Damascus, so a restart at 10:00 does not lose the day, and the mark on the reservation makes each
 * one go out exactly once. Each reservation is its own transaction; a failure is logged and the next one still runs,
 * and batches are read by keyset so rows that keep failing do not hold up the later ones. Lock order (see
 * {@code RewardsRepository}): the member's locks, then the reservation.
 */
@Service
@Profile("local-postgres")
public class RewardReminders {
  static final int BATCH = 200;
  private static final Logger LOG = LoggerFactory.getLogger(RewardReminders.class);
  private final RewardsRepository repository;
  private final RewardMemberLocks locks;
  private final RewardEvents events;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final boolean enabled;

  public RewardReminders(RewardsRepository repository, RewardMemberLocks locks, RewardEvents events,
      @Qualifier("rewardsTransactions") TransactionTemplate tx, Clock clock,
      @Value("${jovx.rewards.reminders-enabled:true}") boolean enabled) {
    this.repository = repository;
    this.locks = locks;
    this.events = events;
    this.tx = tx;
    this.clock = clock;
    this.enabled = enabled;
  }

  @Scheduled(cron = "0 0 10-20 * * *", zone = "Asia/Damascus")
  void hourly() {
    if (!enabled) return;
    try {
      run();
    } catch (RuntimeException e) {
      LOG.warn("Reward reminder run failed; it runs again next hour", e);
    }
  }

  /** Returns how many reminders were raised. */
  public int run() {
    var start = clock.instant();
    LocalDate horizon = LocalDate.ofInstant(start, RewardRules.DAMASCUS).plusDays(RewardRules.REMINDER_DAYS);
    int sent = 0;
    Reservation after = null;
    while (true) {
      var due = repository.remindable(start, horizon, after, BATCH);
      for (var r : due) {
        try {
          if (Boolean.TRUE.equals(remind(r))) sent++;
        } catch (RuntimeException e) {
          LOG.warn("Could not remind reward reservation {}", r.id(), e);
        }
      }
      if (due.size() < BATCH) return sent;
      after = due.get(due.size() - 1);
    }
  }

  private Boolean remind(Reservation due) {
    return tx.execute(s -> {
      var now = clock.instant();
      if (!locks.hold(due.memberAccount())) return false;
      var r = repository.lockReservation(due.id()).orElse(null);
      if (r == null || !RewardRules.reminderDue(r, now)) return false;
      if (!repository.markReminded(r.id(), now)) return false;
      events.reminder(r, now);
      return true;
    });
  }
}
