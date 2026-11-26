package com.jovx.api.notifications.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.dto.NotificationDtos.*;
import com.jovx.api.notifications.model.NotificationModels.*;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.ErasedAccounts;
import java.time.*;
import java.util.*;
import java.util.stream.IntStream;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

/** The weekly inbox, the member's push settings, device details and the support read port. */
class NotificationFeedServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private final NotificationRepository repository = mock(NotificationRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final NotificationService service =
      new NotificationService(repository, actors, tx, clock, mock(ErasedAccounts.class));
  private final PushSettingsService settings = new PushSettingsService(repository, actors, tx, clock);
  private final UUID actor = UUID.randomUUID(), sid = UUID.randomUUID();
  private final Week week = Week.of(0, NOW);

  @BeforeEach
  void nothingUnread() {
    when(repository.unreadSummary(actor)).thenReturn(new Unread(0, 0, 0));
  }

  @AfterEach
  void noLeftoverTransaction() {
    TransactionSynchronizationManager.setActualTransactionActive(false);
  }

  private static String code(org.junit.jupiter.api.function.Executable call) {
    return assertThrows(DomainException.class, call).code();
  }

  private WeeklyInboxView weekly(int offset, String before, String beforeId, int limit) {
    return service.weekly(actor, sid, "MEMBER", offset, before, beforeId, limit);
  }

  private List<Notification> found(int count) {
    return IntStream.range(0, count).mapToObj(i -> new Notification(UUID.randomUUID(), actor, Notifier.SALE_RECEIPT,
        "title", "body", Map.of(), NOW.minusSeconds(i).plusNanos(123_456_000), null)).toList();
  }

  @Test
  void aPageThatHasMoreHandsOutTheCursorOfItsLastItem() {
    var rows = found(3);
    when(repository.week(actor, week, null, 3)).thenReturn(rows);
    when(repository.unreadSummary(actor)).thenReturn(new Unread(9, 2, 1));

    var page = weekly(0, null, null, 2);

    assertEquals(week.start(), page.weekStart());
    assertEquals(week.end(), page.weekEnd());
    assertEquals(2, page.items().size());
    assertTrue(page.hasMore());
    assertEquals(rows.get(1).createdAt().toString(), page.nextBeforeCreatedAt());
    assertEquals(rows.get(1).id(), page.nextBeforeId());
    assertEquals(new UnreadSummaryView(9, 2, 0, 0, 1), page.unread());

    when(repository.week(actor, week, new Cursor(rows.get(1).createdAt(), rows.get(1).id()), 3))
        .thenReturn(rows.subList(2, 3));
    var last = weekly(0, page.nextBeforeCreatedAt(), page.nextBeforeId().toString(), 2);
    assertEquals(List.of(rows.get(2).id()), last.items().stream().map(NotificationView::id).toList());
    assertFalse(last.hasMore());
    assertNull(last.nextBeforeCreatedAt());
    assertNull(last.nextBeforeId());
  }

  @Test
  void theLimitIsKeptBetweenOneAndAHundred() {
    weekly(0, null, null, 0);
    weekly(0, null, null, 5000);
    verify(repository).week(actor, week, null, 2);
    verify(repository).week(actor, week, null, 101);
  }

  @Test
  void weeksOutsideTheRangeAreRefused() {
    for (int offset : new int[] {-1, Week.MAX_OFFSET + 1, Integer.MAX_VALUE, Integer.MIN_VALUE})
      assertEquals("INVALID_WEEK", code(() -> weekly(offset, null, null, 30)));
    verify(repository, never()).week(any(), any(), any(), anyInt());
    weekly(Week.MAX_OFFSET, null, null, 30);
    verify(repository).week(actor, Week.of(Week.MAX_OFFSET, NOW), null, 31);
  }

  @Test
  void theCursorNeedsBothPartsInsideTheRequestedWeek() {
    String id = UUID.randomUUID().toString(), inside = week.start().toString();
    for (var cursor : List.of(Arrays.asList(inside, null), Arrays.asList(null, id), Arrays.asList(inside, "nope"),
        Arrays.asList("nope", id), Arrays.asList(week.end().toString(), id),
        Arrays.asList(week.start().minusSeconds(1).toString(), id)))
      assertEquals("INVALID_CURSOR", code(() -> weekly(0, cursor.get(0), cursor.get(1), 30)), cursor.toString());
    // Inside this week is outside the one before it.
    assertEquals("INVALID_CURSOR", code(() -> weekly(1, inside, id, 30)));
    verify(repository, never()).week(any(), any(), any(), anyInt());
    weekly(0, inside, id, 30);
    verify(repository).week(actor, week, new Cursor(week.start(), UUID.fromString(id)), 31);
  }

  @Test
  void aCursorDoesNotCarryOverTheSaturdayRolloverSoTheClientStartsAgain() {
    var time = mock(Clock.class);
    var rolling = new NotificationService(repository, actors, tx, time, mock(ErasedAccounts.class));
    Instant lastSecond = week.end().minusSeconds(1);
    when(time.instant()).thenReturn(lastSecond);
    var row = new Notification(UUID.randomUUID(), actor, Notifier.SALE_RECEIPT, "title", "body", Map.of(),
        lastSecond.minusSeconds(1), null);
    when(repository.week(actor, week, null, 2)).thenReturn(List.of(row, row));
    var first = rolling.weekly(actor, sid, "MEMBER", 0, null, null, 1);
    assertTrue(first.hasMore());

    when(time.instant()).thenReturn(week.end());
    var refused = assertThrows(DomainException.class, () -> rolling.weekly(actor, sid, "MEMBER", 0,
        first.nextBeforeCreatedAt(), first.nextBeforeId().toString(), 1));
    assertEquals("INVALID_CURSOR", refused.code());

    var restarted = rolling.weekly(actor, sid, "MEMBER", 0, null, null, 1);
    assertEquals(week.end(), restarted.weekStart(), "the first page is now of the new week");
    verify(repository).week(actor, Week.of(0, week.end()), null, 2);
  }

  @Test
  void rolesWithoutAnInboxReadNoWeek() {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER_EMPLOYEE")) {
      var refused = assertThrows(DomainException.class,
          () -> service.weekly(actor, sid, role, 0, null, null, 30));
      assertEquals(Kind.FORBIDDEN, refused.kind());
    }
    verifyNoInteractions(repository, actors);
  }

  private static PushSettingsBody body(boolean support, boolean quiet, String start, String end) {
    return new PushSettingsBody(true, false, true, false, true, false, support,
        new QuietHoursBody(quiet, start, end));
  }

  @Test
  void nothingStoredReadsAsTheDefaults() {
    var read = settings.read(actor, sid);
    assertEquals(new PushSettingsBody(true, true, true, true, true, true, true,
        new QuietHoursBody(false, "22:00", "08:00")), read);
    verify(actors).requireRole(actor, sid, "MEMBER");
    verify(repository, never()).savePushSettings(any(), any(), any());
  }

  @Test
  void savingReplacesEverythingAndReleasesWaitingPushes() {
    var request = body(false, true, "23:30", "06:05");

    assertEquals(request, settings.save(actor, sid, request));

    var order = inOrder(actors, repository);
    order.verify(actors).requireRole(actor, sid, "MEMBER");
    order.verify(repository).savePushSettings(actor, new PushSettings(true, false, true, false, true, false, false,
        new QuietHours(true, LocalTime.of(23, 30), LocalTime.of(6, 5))), NOW);
    order.verify(repository).releaseDeferred(actor, "QUIET_HOURS", NOW);
  }

  @Test
  void anEmptyWindowIsRefusedEvenWhileSwitchedOff() {
    for (boolean enabled : new boolean[] {true, false}) {
      var refused = assertThrows(DomainException.class,
          () -> settings.save(actor, sid, body(true, enabled, "08:00", "08:00")));
      assertEquals(Kind.INVALID, refused.kind());
      assertEquals("INVALID_QUIET_HOURS", refused.code());
    }
    verifyNoInteractions(repository);
  }

  @Test
  void aWindowLongerThanSixteenHoursIsRefused() {
    for (boolean enabled : new boolean[] {true, false}) {
      var refused = assertThrows(DomainException.class,
          () -> settings.save(actor, sid, body(true, enabled, "22:00", "14:01")));
      assertEquals("INVALID_QUIET_HOURS", refused.code());
    }
    verifyNoInteractions(repository);
    settings.save(actor, sid, body(true, true, "22:00", "14:00"));
    verify(repository).savePushSettings(any(), any(), any());
  }

  @Test
  void deviceDetailsAreStoredTrimmedAndBlankOnesNotAtAll() {
    service.registerDevice(actor, sid, "MEMBER", new DeviceRequest(" token ", Platform.ANDROID, " 1.2.3 ", "ar_SY"));
    service.registerDevice(actor, sid, "PARTNER", new DeviceRequest("old", Platform.IOS, null, "  "));
    verify(repository).saveToken(actor, "token", Platform.ANDROID, "1.2.3", "ar_SY", NOW);
    verify(repository).saveToken(actor, "old", Platform.IOS, null, null, NOW);
  }

  @Test
  void supportReadsActOnlyInsideTheCallersTransaction() {
    var ticket = UUID.randomUUID();
    assertThrows(IllegalStateException.class, () -> service.markSupportRepliesRead(actor, ticket, null, NOW));
    verifyNoInteractions(repository);

    TransactionSynchronizationManager.setActualTransactionActive(true);
    service.markSupportRepliesRead(actor, ticket, NOW, NOW);
    verify(repository).markSupportRepliesRead(actor, ticket, NOW, NOW);
  }
}
