package com.jovx.api.membership.service;

import com.jovx.api.membership.repository.MembershipRepository;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * User answer 2026-11-22: remind a member 7 days before the term ends and on the day itself,
 * at 10:00 Damascus time. Each (member, term end, stage) is reminded once, even across reruns, so the run
 * repeats every hour until 20:00: an instance that was down or restarting at 10:00 still reminds that day.
 */
@Service
@Profile("local-postgres")
public class MembershipReminders {
  private final MembershipRepository repository;
  private final MembershipNotices notices;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final boolean enabled;

  public MembershipReminders(MembershipRepository repository, MembershipNotices notices,
      @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock,
      @Value("${jovx.membership.expiry-reminders-enabled:true}") boolean enabled) {
    this.repository = repository; this.notices = notices; this.tx = tx; this.clock = clock; this.enabled = enabled;
  }

  @Scheduled(cron = "0 0 10-20 * * *", zone = "Asia/Damascus")
  void hourly() {
    if (enabled) run();
  }

  /** Returns how many reminders were raised. */
  public int run() {
    Integer sent = tx.execute(s -> {
      Instant now = clock.instant();
      LocalDate today = now.atZone(MembershipNotices.DAMASCUS).toLocalDate();
      return remind(today.plusDays(7), "D7", false, now) + remind(today, "D0", true, now);
    });
    return sent == null ? 0 : sent;
  }

  private int remind(LocalDate day, String stage, boolean today, Instant now) {
    var from = day.atStartOfDay(MembershipNotices.DAMASCUS).toInstant();
    var to = day.plusDays(1).atStartOfDay(MembershipNotices.DAMASCUS).toInstant();
    int count = 0;
    for (var m : repository.membersExpiringBetween(from, to)) {
      if (!repository.recordReminder(m.accountId(), m.expiresAt(), stage, now)) continue;
      if (notices.expiring(m.accountId(), m.expiresAt(), today, now)) count++;
    }
    return count;
  }
}
