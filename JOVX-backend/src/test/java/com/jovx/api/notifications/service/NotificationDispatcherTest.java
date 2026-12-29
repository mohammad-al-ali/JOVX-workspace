package com.jovx.api.notifications.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.model.NotificationModels.*;
import com.jovx.api.notifications.push.PushSender;
import com.jovx.api.notifications.repository.NotificationRepository;
import java.time.*;
import java.util.*;
import java.util.stream.IntStream;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** Category switches, quiet hours with retries, the batch and what a push carries. */
class NotificationDispatcherTest {
  /** 23:00 in Damascus, inside the default window once it is switched on. */
  private static final Instant NIGHT = Instant.parse("2026-11-26T20:00:00Z");
  private static final Instant MORNING = Instant.parse("2026-11-27T05:00:00Z");
  private static final Instant RECHECK = NIGHT.plus(Duration.ofMinutes(15));
  private static final QuietHours QUIET = new QuietHours(true, LocalTime.of(22, 0), LocalTime.of(8, 0));
  private final NotificationRepository repository = mock(NotificationRepository.class);
  private final PushSender sender = mock(PushSender.class);
  private final Clock clock = mock(Clock.class);
  private final PlatformTransactionManager transactions = mock(PlatformTransactionManager.class);
  private final NotificationDispatcher dispatcher = new NotificationDispatcher(repository, sender,
      new TransactionTemplate(transactions), clock, true);
  private final UUID member = UUID.randomUUID();

  @BeforeEach
  void aDeviceAtNight() {
    at(NIGHT);
    when(sender.configured()).thenReturn(true);
    when(sender.send(any(), any(), any(), any())).thenReturn(PushResult.SENT);
    when(repository.tokens(any())).thenReturn(List.of("device"));
  }

  private void at(Instant now) {
    when(clock.instant()).thenReturn(now);
  }

  private Pending pending(String kind, int attempts) {
    return new Pending(UUID.randomUUID(), member, kind, "title", "body",
        Map.of("ticketId", "t-1", "cancellationId", "c-1"), attempts, null, false);
  }

  /** Each query locks the next of these rows; afterwards nothing is due. */
  private void due(Pending... rows) {
    due(List.of(rows));
  }

  private void due(List<Pending> rows) {
    var queue = new ArrayDeque<>(rows);
    when(repository.lockDue(any(), anyInt()))
        .thenAnswer(call -> queue.isEmpty() ? List.of() : List.of(queue.poll()));
  }

  private List<Pending> messages(UUID account, int count) {
    return IntStream.range(0, count).mapToObj(i ->
        new Pending(UUID.randomUUID(), account, Notifier.MEMBER_MESSAGE, "title", "body", Map.of(), 0, null, false))
        .toList();
  }

  private void settings(PushSettings value) {
    when(repository.pushSettings(member)).thenReturn(Optional.of(value));
  }

  private static PushSettings quietWith(boolean savings, boolean support) {
    return new PushSettings(true, true, true, true, savings, true, support, QUIET);
  }

  private void nothingWasSent() {
    verify(sender, never()).send(any(), any(), any(), any());
  }

  @Test
  void aSwitchedOffCategoryIsSkippedWithItsReason() {
    settings(quietWith(false, false));
    var receipt = pending(Notifier.SALE_RECEIPT, 0);
    var reply = pending(Notifier.SUPPORT_REPLY, 2);
    due(receipt, reply);

    assertEquals(2, dispatcher.dispatchDue());

    // Switched off wins over quiet hours: nothing is left waiting.
    verify(repository).finish(receipt.notificationId(), OutboxStatus.SKIPPED, 1, "CATEGORY_OFF", NIGHT);
    verify(repository).finish(reply.notificationId(), OutboxStatus.SKIPPED, 3, "CATEGORY_OFF", NIGHT);
    verify(repository, never()).defer(any(), any(), any(), any());
    nothingWasSent();
  }

  @Test
  void membershipAccountAndGeneralPushesHaveNoSwitch() {
    settings(new PushSettings(false, false, false, false, false, false, false, QuietHours.DEFAULT));
    due(pending(Notifier.MEMBERSHIP_RENEWED, 0), pending(Notifier.MEMBERSHIP_EXPIRING, 0),
        pending(Notifier.SALE_CANCEL_REQUESTED, 0), pending(Notifier.MEMBER_MESSAGE, 0));

    dispatcher.dispatchDue();

    verify(sender, times(4)).send(eq("device"), eq("title"), eq("body"), any());
  }

  @Test
  void aMutedKindStaysBlockedWhateverTheSettingsSay() {
    var receipt = pending(Notifier.SALE_RECEIPT, 0);
    when(repository.muted(member, Notifier.SALE_RECEIPT)).thenReturn(true);
    settings(PushSettings.DEFAULT);
    due(receipt);

    dispatcher.dispatchDue();

    verify(repository).finish(receipt.notificationId(), OutboxStatus.SKIPPED, 1, "MUTED", NIGHT);
    nothingWasSent();
  }

  @Test
  void quietHoursPostponeWithoutUsingAnAttempt() {
    settings(quietWith(true, true));
    var rows = new Pending[] {pending(Notifier.SALE_RECEIPT, 0), pending(Notifier.SUPPORT_REPLY, 3),
        pending(Notifier.MEMBERSHIP_EXPIRING, 0), pending(Notifier.MEMBER_MESSAGE, 5)};
    due(rows);

    assertEquals(4, dispatcher.dispatchDue());

    for (var row : rows) verify(repository).defer(row.notificationId(), RECHECK, "QUIET_HOURS", NIGHT);
    verify(repository, never()).finish(any(), any(), anyInt(), any(), any());
    verify(repository, never()).retryLater(any(), anyInt(), any(), any(), any());
    nothingWasSent();
  }

  @Test
  void aWaitingPushIsLookedAtAgainWithinAQuarterOfAnHourAndNeverAfterTheEnd() {
    settings(quietWith(true, true));
    var row = pending(Notifier.SALE_RECEIPT, 0);
    var nearTheEnd = MORNING.minus(Duration.ofMinutes(15));
    for (var step : List.of(List.of(nearTheEnd.minusSeconds(1), MORNING.minusSeconds(1)),
        List.of(nearTheEnd, MORNING), List.of(MORNING.minusSeconds(1), MORNING))) {
      at(step.get(0));
      due(row);
      dispatcher.dispatchDue();
      verify(repository).defer(row.notificationId(), step.get(1), "QUIET_HOURS", step.get(0));
    }
    nothingWasSent();
  }

  @Test
  void settingsChangedWhileAPushWaitsApplyAtTheNextLook() {
    var row = pending(Notifier.SALE_RECEIPT, 0);
    settings(quietWith(true, true));
    due(row);
    dispatcher.dispatchDue();
    nothingWasSent();

    settings(PushSettings.DEFAULT);
    at(RECHECK);
    due(row);
    dispatcher.dispatchDue();
    verify(repository).finish(row.notificationId(), OutboxStatus.SENT, 1, null, RECHECK);
  }

  @Test
  void aCancellationRequestDoesNotWait() {
    settings(quietWith(false, false));
    var request = pending(Notifier.SALE_CANCEL_REQUESTED, 0);
    due(request);

    dispatcher.dispatchDue();

    verify(repository).finish(request.notificationId(), OutboxStatus.SENT, 1, null, NIGHT);
    verify(repository, never()).defer(any(), any(), any(), any());
  }

  @Test
  void aPushHeldByQuietHoursAndReadInTheAppNeverRings() {
    settings(quietWith(true, true));
    var row = held(Notifier.SALE_RECEIPT, "QUIET_HOURS", true);
    for (Instant moment : List.of(NIGHT, MORNING)) {
      at(moment);
      due(row);
      dispatcher.dispatchDue();
      verify(repository).finish(row.notificationId(), OutboxStatus.SKIPPED, 0, "READ_WHILE_QUIET", moment);
    }
    nothingWasSent();
  }

  @Test
  void aHeldPushStillUnreadRingsWhenTheWindowEnds() {
    settings(quietWith(true, true));
    at(MORNING);
    var row = held(Notifier.SALE_RECEIPT, "QUIET_HOURS", false);
    due(row);
    dispatcher.dispatchDue();
    verify(repository).finish(row.notificationId(), OutboxStatus.SENT, 1, null, MORNING);
  }

  @Test
  void readingDoesNotStopAPushThatQuietHoursNeverHeld() {
    var rows = List.of(held(Notifier.SALE_RECEIPT, null, true), held(Notifier.SALE_RECEIPT, "RETRY", true));
    due(rows);
    dispatcher.dispatchDue();
    for (var row : rows) verify(repository).finish(row.notificationId(), OutboxStatus.SENT, 1, null, NIGHT);
  }

  private Pending held(String kind, String lastError, boolean read) {
    return new Pending(UUID.randomUUID(), member, kind, "title", "body", Map.of(), 0, lastError, read);
  }

  @Test
  void aRetryThatFallsIntoTheWindowWaitsAndKeepsCountingFromWhereItWas() {
    settings(quietWith(true, true));
    when(sender.send(any(), any(), any(), any())).thenReturn(PushResult.RETRY);
    var row = pending(Notifier.SALE_RECEIPT, 2);

    due(row);
    dispatcher.dispatchDue();
    verify(repository).defer(row.notificationId(), RECHECK, "QUIET_HOURS", NIGHT);
    nothingWasSent();

    at(MORNING);
    due(row);
    dispatcher.dispatchDue();
    verify(repository).retryLater(row.notificationId(), 3, MORNING.plus(Rules.backoff(3)), "RETRY", MORNING);
  }

  @Test
  void theWindowIsReadAtEachSendWhileOnlyRowsDueAtTheStartAreTaken() {
    settings(quietWith(true, true));
    Instant started = Instant.parse("2026-11-26T18:59:59Z"), later = Instant.parse("2026-11-26T19:00:01Z");
    when(clock.instant()).thenReturn(started, later);
    var row = pending(Notifier.SALE_RECEIPT, 0);
    due(row);

    dispatcher.dispatchDue();

    verify(repository).defer(row.notificationId(), later.plus(Duration.ofMinutes(15)), "QUIET_HOURS", later);
    verify(repository, times(2)).lockDue(started, 1);
    nothingWasSent();
  }

  @Test
  void aRetryIsCountedFromItsOwnSendAndNotTakenAgainInTheSameRun() {
    Instant later = NIGHT.plus(Duration.ofMinutes(5));
    when(clock.instant()).thenReturn(NIGHT, later);
    when(sender.send(any(), any(), any(), any())).thenReturn(PushResult.RETRY);
    var row = pending(Notifier.LOW_BALANCE, 0);
    due(row);

    dispatcher.dispatchDue();

    verify(repository).retryLater(row.notificationId(), 1, later.plus(Rules.backoff(1)), "RETRY", later);
    verify(repository, times(2)).lockDue(NIGHT, 1);
  }

  @Test
  void eachRowIsCommittedBeforeTheNextOneIsSent() {
    var first = pending(Notifier.LOW_BALANCE, 0);
    var second = pending(Notifier.LOW_BALANCE, 0);
    due(first, second);
    when(sender.send(any(), any(), any(), any())).thenReturn(PushResult.SENT)
        .thenThrow(new IllegalStateException("broken"));

    assertThrows(IllegalStateException.class, dispatcher::dispatchDue);

    var order = inOrder(repository, sender, transactions);
    order.verify(sender).send(any(), any(), any(), any());
    order.verify(repository).finish(first.notificationId(), OutboxStatus.SENT, 1, null, NIGHT);
    order.verify(transactions).commit(any());
    order.verify(sender).send(any(), any(), any(), any());
    order.verify(transactions).rollback(any());
    verify(transactions, times(1)).commit(any());
  }

  @Test
  void anAccountWithoutStoredSettingsIsNeverHeldBack() {
    due(pending(Notifier.LOW_BALANCE, 0), pending(Notifier.PRODUCT_REVIEWED, 0));

    dispatcher.dispatchDue();

    verify(sender, times(2)).send(any(), any(), any(), any());
    verify(repository, never()).defer(any(), any(), any(), any());
  }

  @Test
  void postponedRowsTakeNoPlaceInTheBatch() {
    var quiet = UUID.randomUUID();
    when(repository.pushSettings(quiet)).thenReturn(Optional.of(quietWith(true, true)));
    var rows = new ArrayList<>(messages(quiet, 30));
    rows.addAll(messages(member, NotificationDispatcher.DEFAULT_BATCH + 5));
    due(rows);

    assertEquals(30 + NotificationDispatcher.DEFAULT_BATCH, dispatcher.dispatchDue(), "30 postponed and the sends of one batch");

    verify(repository, times(30)).defer(any(), any(), any(), any());
    verify(sender, times(NotificationDispatcher.DEFAULT_BATCH)).send(any(), any(), any(), any());
    verify(transactions, times(30 + NotificationDispatcher.DEFAULT_BATCH)).commit(any());
  }

  @Test
  void oneRunLooksAtALimitedNumberOfPostponedRows() {
    settings(quietWith(true, true));
    due(messages(member, NotificationDispatcher.MAX_EXAMINED + 10));

    assertEquals(NotificationDispatcher.MAX_EXAMINED, dispatcher.dispatchDue());
    assertEquals(10, dispatcher.dispatchDue());
  }

  @Test
  void tokensOfAnotherProjectAreForgottenOnlyOnceTheKeyIsKnownToWork() {
    when(repository.tokens(any())).thenReturn(List.of("new", "old"));
    when(sender.send(eq("old"), any(), any(), any())).thenReturn(PushResult.WRONG_PROJECT);
    var reached = pending(Notifier.LOW_BALANCE, 0);
    due(reached);
    dispatcher.dispatchDue();
    verify(repository).finish(reached.notificationId(), OutboxStatus.SENT, 1, null, NIGHT);
    verify(repository).forgetToken("old");

    // Every phone refused: the server's own key may be wrong, so none is forgotten.
    when(sender.send(any(), any(), any(), any())).thenReturn(PushResult.WRONG_PROJECT);
    var refused = pending(Notifier.LOW_BALANCE, 0);
    due(refused);
    dispatcher.dispatchDue();
    verify(repository).finish(refused.notificationId(), OutboxStatus.FAILED, 1, "WRONG_FIREBASE_PROJECT", NIGHT);
    verify(repository, times(1)).forgetToken(any());
  }

  @Test
  @SuppressWarnings("unchecked")
  void thePushCarriesWhereToGoBesideTheKindAndId() {
    var reply = pending(Notifier.SUPPORT_REPLY, 0);
    due(reply);

    dispatcher.dispatchDue();

    ArgumentCaptor<Map<String, String>> data = ArgumentCaptor.forClass(Map.class);
    verify(sender).send(any(), any(), any(), data.capture());
    assertEquals(Map.of("ticketId", "t-1", "cancellationId", "c-1", "kind", "SUPPORT_REPLY", "notificationId",
        reply.notificationId().toString(), "category", "SUPPORT", "actionType", "support", "actionValue", "t-1",
        "priority", "NORMAL"), data.getValue());
  }
}
