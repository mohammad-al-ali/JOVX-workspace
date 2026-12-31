package com.jovx.api.notifications.service;

import static com.jovx.api.notifications.model.NotificationModels.*;

import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.model.NotificationModels.*;
import com.jovx.api.notifications.push.PushSender;
import com.jovx.api.notifications.repository.NotificationRepository;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Sends committed notifications, one transaction per row. The row is locked with SKIP LOCKED, so several
 * instances never send one notification twice; transient failures retry with backoff up to MAX_ATTEMPTS. A
 * member's switched off categories and quiet hours are read at each send, so retries obey them too.
 */
@Service
@Profile("local-postgres")
public class NotificationDispatcher {
  /** Pushes sent per run; a message to every member is one row each, so this sets how fast it reaches them. */
  static final int DEFAULT_BATCH = 100;
  /** Deferred rows take no place in the batch; this bounds how many rows one run may look at. */
  static final int MAX_EXAMINED = 500;
  static final String QUIET_HOURS = "QUIET_HOURS";
  static final String READ_WHILE_QUIET = "READ_WHILE_QUIET";
  /** A push waiting for quiet hours to end is looked at again this often, so changed settings reach it. */
  static final Duration QUIET_RECHECK = Duration.ofMinutes(15);

  private enum Step { IDLE, HANDLED, DEFERRED }
  private final NotificationRepository repository;
  private final PushSender sender;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final boolean enabled;
  @Value("${jovx.notifications.dispatch-batch:100}")
  private int batch = DEFAULT_BATCH;

  public NotificationDispatcher(NotificationRepository repository, PushSender sender,
      @Qualifier("notificationTransactions") TransactionTemplate tx, Clock clock,
      @Value("${jovx.notifications.dispatch-enabled:true}") boolean enabled) {
    this.repository = repository; this.sender = sender; this.tx = tx; this.clock = clock; this.enabled = enabled;
  }

  @Scheduled(fixedDelayString = "${jovx.notifications.dispatch-interval:5s}", initialDelayString = "20s")
  void scheduled() {
    if (enabled) dispatchDue();
  }

  /**
   * Daily at 00:30 Damascus: inboxes keep {@link NotificationModels#RETENTION} of history. Inside the hours the
   * instance is kept awake (07:00 to 01:00); asleep, it would miss the run.
   */
  @Scheduled(cron = "0 30 0 * * *", zone = "Asia/Damascus")
  void dailyCleanup() {
    if (enabled) purge();
  }

  public int purge() {
    Integer deleted = tx.execute(s -> repository.purgeBefore(clock.instant().minus(RETENTION)));
    return deleted == null ? 0 : deleted;
  }

  /** One batch; returns how many notifications were handled, the deferred ones included. */
  public int dispatchDue() {
    // Only rows due when the run starts: one retried during a long run waits for a later run.
    Instant started = clock.instant();
    int examined = 0, places = Math.max(1, Math.min(batch, MAX_EXAMINED));
    while (places > 0 && examined < MAX_EXAMINED) {
      Step step = tx.execute(s -> next(started));
      if (step == Step.IDLE) break;
      examined++;
      if (step == Step.HANDLED) places--;
    }
    return examined;
  }

  /**
   * Locks one due row and handles it in the caller's transaction, so a lock is held, and a failure rolls
   * back, no further than that row. A handled row is no longer due.
   */
  private Step next(Instant dueBy) {
    var due = repository.lockDue(dueBy, 1);
    if (due.isEmpty()) return Step.IDLE;
    return deliver(due.getFirst(), clock.instant()) ? Step.HANDLED : Step.DEFERRED;
  }

  /** False when the push was only postponed: its attempts are kept and it takes no place in the batch. */
  private boolean deliver(Pending n, Instant now) {
    // A push held back by quiet hours that the recipient has meanwhile read in the app never rings.
    if (n.read() && QUIET_HOURS.equals(n.lastError())) {
      repository.finish(n.notificationId(), OutboxStatus.SKIPPED, n.attempts(), READ_WHILE_QUIET, now);
      return true;
    }
    int attempts = n.attempts() + 1;
    if (repository.muted(n.accountId(), n.kind())) {
      repository.finish(n.notificationId(), OutboxStatus.SKIPPED, attempts, "MUTED", now);
      return true;
    }
    var shown = Presentation.of(n.kind(), n.data());
    var settings = settings(n.accountId());
    if (!settings.allows(shown.category())) {
      repository.finish(n.notificationId(), OutboxStatus.SKIPPED, attempts, "CATEGORY_OFF", now);
      return true;
    }
    // A request to cancel a purchase never waits.
    var quietUntil = Notifier.SALE_CANCEL_REQUESTED.equals(n.kind())
        ? Optional.<Instant>empty() : settings.quietHours().endOfWindow(now);
    if (quietUntil.isPresent()) {
      Instant recheck = now.plus(QUIET_RECHECK), end = quietUntil.get();
      repository.defer(n.notificationId(), end.isBefore(recheck) ? end : recheck, QUIET_HOURS, now);
      return false;
    }
    send(n, shown, attempts, now);
    return true;
  }

  /** Only members store settings, so everyone else gets the defaults, which block and delay nothing. */
  private PushSettings settings(UUID account) {
    return repository.pushSettings(account).orElse(PushSettings.DEFAULT);
  }

  private void send(Pending n, Presentation shown, int attempts, Instant now) {
    if (!sender.configured()) {
      repository.finish(n.notificationId(), OutboxStatus.SKIPPED, attempts, "PUSH_NOT_CONFIGURED", now);
      return;
    }
    var tokens = repository.tokens(n.accountId());
    if (tokens.isEmpty()) {
      repository.finish(n.notificationId(), OutboxStatus.SKIPPED, attempts, "NO_DEVICE", now);
      return;
    }
    boolean sent = false, retry = false;
    var foreign = new java.util.ArrayList<String>();
    // The app routes a tapped push by its kind (receipt, wallet, products, inbox ...).
    var data = new java.util.HashMap<>(n.data());
    data.put("kind", n.kind());
    data.put("notificationId", n.notificationId().toString());
    data.put("category", shown.category().name());
    data.put("actionType", shown.actionType());
    data.put("actionValue", shown.actionValue());
    data.put("priority", shown.priority().name());
    for (String token : tokens) {
      switch (sender.send(token, n.title(), n.body(), data)) {
        case SENT -> sent = true;
        case INVALID_TOKEN -> repository.forgetToken(token);
        case WRONG_PROJECT -> foreign.add(token);
        case RETRY -> retry = true;
        case FAILED -> { }
      }
    }
    if (sent) {
      // Another phone was reached, so the server's key is right and these tokens are left over from another
      // project. When nothing was reached the key itself may be the wrong one: then no phone is forgotten.
      foreign.forEach(repository::forgetToken);
      repository.finish(n.notificationId(), OutboxStatus.SENT, attempts, null, now);
    }
    else if (retry && attempts < MAX_ATTEMPTS)
      repository.retryLater(n.notificationId(), attempts, now.plus(Rules.backoff(attempts)), "RETRY", now);
    else repository.finish(n.notificationId(), OutboxStatus.FAILED, attempts,
        retry ? "RETRIES_EXHAUSTED" : foreign.isEmpty() ? "REFUSED" : "WRONG_FIREBASE_PROJECT", now);
  }
}
