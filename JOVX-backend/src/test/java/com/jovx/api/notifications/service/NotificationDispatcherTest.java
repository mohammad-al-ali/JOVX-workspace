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
  private static final QuietHours QUIET = new QuietHours(true, LocalTime.of(22, 0), LocalTime.of(8, 0));
  private final NotificationRepository repository = mock(NotificationRepository.class);
  private final PushSender sender = mock(PushSender.class);
  private final Clock clock = mock(Clock.class);
  private final NotificationDispatcher dispatcher = new NotificationDispatcher(repository, sender,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), clock, true);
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
        Map.of("ticketId", "t-1", "cancellationId", "c-1"), attempts);
  }

  private void due(Pending... rows) {
    when(repository.lockDue(any(), anyInt())).thenReturn(List.of(rows), List.of());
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
  void quietHoursPostponeToTheEndOfTheWindowWithoutUsingAnAttempt() {
    settings(quietWith(true, true));
    var rows = new Pending[] {pending(Notifier.SALE_RECEIPT, 0), pending(Notifier.SUPPORT_REPLY, 3),
        pending(Notifier.MEMBERSHIP_EXPIRING, 0), pending(Notifier.MEMBER_MESSAGE, 5)};
    due(rows);

    assertEquals(4, dispatcher.dispatchDue());

    for (var row : rows) verify(repository).defer(row.notificationId(), MORNING, "QUIET_HOURS", NIGHT);
    verify(repository, never()).finish(any(), any(), anyInt(), any(), any());
    verify(repository, never()).retryLater(any(), anyInt(), any(), any(), any());
    nothingWasSent();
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
  void aRetryThatFallsIntoTheWindowWaitsAndKeepsCountingFromWhereItWas() {
    settings(quietWith(true, true));
    when(sender.send(any(), any(), any(), any())).thenReturn(PushResult.RETRY);
    var row = pending(Notifier.SALE_RECEIPT, 2);

    due(row);
    dispatcher.dispatchDue();
    verify(repository).defer(row.notificationId(), MORNING, "QUIET_HOURS", NIGHT);
    nothingWasSent();

    at(MORNING);
    due(row);
    dispatcher.dispatchDue();
    verify(repository).retryLater(row.notificationId(), 3, MORNING.plus(Rules.backoff(3)), "RETRY", MORNING);
  }

  @Test
  void theWindowIsReadAtEachSendNotAtTheStartOfTheRun() {
    settings(quietWith(true, true));
    Instant justBefore = Instant.parse("2026-11-26T18:59:59Z"), started = Instant.parse("2026-11-26T19:00:01Z");
    when(clock.instant()).thenReturn(justBefore, started);
    var row = pending(Notifier.SALE_RECEIPT, 0);
    due(row);

    dispatcher.dispatchDue();

    verify(repository).defer(row.notificationId(), MORNING, "QUIET_HOURS", justBefore);
    nothingWasSent();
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
    settings(quietWith(true, true));
    var waiting = IntStream.range(0, 20).mapToObj(i -> pending(Notifier.MEMBER_MESSAGE, 0)).toList();
    var urgent = pending(Notifier.SALE_CANCEL_REQUESTED, 0);
    when(repository.lockDue(any(), anyInt())).thenReturn(waiting, List.of(urgent));

    assertEquals(21, dispatcher.dispatchDue());

    verify(repository, times(2)).lockDue(NIGHT, 20);
    verify(repository).finish(urgent.notificationId(), OutboxStatus.SENT, 1, null, NIGHT);
  }

  @Test
  void aRunAsksOnlyForTheFreePlacesAndStopsAfterTwentySends() {
    var other = UUID.randomUUID();
    when(repository.pushSettings(other)).thenReturn(Optional.of(quietWith(true, true)));
    var first = new ArrayList<>(IntStream.range(0, 19).mapToObj(i -> pending(Notifier.MEMBER_MESSAGE, 0)).toList());
    first.add(new Pending(UUID.randomUUID(), other, Notifier.MEMBER_MESSAGE, "title", "body", Map.of(), 0));
    when(repository.lockDue(any(), anyInt())).thenReturn(first, List.of(pending(Notifier.MEMBER_MESSAGE, 0)));

    assertEquals(21, dispatcher.dispatchDue());

    verify(repository).lockDue(NIGHT, 20);
    verify(repository).lockDue(NIGHT, 1);
    verify(repository, times(2)).lockDue(any(), anyInt());
    verify(sender, times(20)).send(any(), any(), any(), any());
  }

  @Test
  void oneRunLooksAtALimitedNumberOfPostponedRows() {
    settings(quietWith(true, true));
    var waiting = IntStream.range(0, 20).mapToObj(i -> pending(Notifier.MEMBER_MESSAGE, 0)).toList();
    when(repository.lockDue(any(), anyInt())).thenReturn(waiting);

    assertEquals(NotificationDispatcher.MAX_EXAMINED, dispatcher.dispatchDue());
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
