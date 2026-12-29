package com.jovx.api.rewards.service;

import static com.jovx.api.common.i18n.TestTexts.containing;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.rewards.model.RewardModels.*;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/** The expiry job, the reminder job and the account deletion part of the points store. */
class RewardMaintenanceTest extends RewardsFixture {
  RewardExpiry expiry;
  RewardReminders reminders;
  RewardsErasureService erasure;
  Product product;

  @BeforeEach
  void jobs() {
    expiry = new RewardExpiry(repository, locks, events, db.transactions(), clock, true);
    reminders = new RewardReminders(repository, locks, events, db.transactions(), clock, true);
    erasure = new RewardsErasureService(repository);
    product = product("سماعة", 500, 2, Visibility.PUBLISHED);
  }

  // ---- expiry ----

  @Test
  void aReservationPastItsLastDayExpiresReturnsThePieceAndNotifiesWithoutReturningPoints() {
    var made = Instant.parse("2026-09-18T10:00:00Z");
    var r = reservation(member, product, made);
    clock.now = r.expiresAt();

    assertEquals(1, expiry.run());

    var kept = stored(r.id());
    assertEquals(Status.EXPIRED, kept.status());
    assertEquals(r.expiresAt(), kept.expiredAt());
    assertEquals(3, stored(product).stock());
    verify(notifier).notify(eq(member), eq(Notifier.REWARD_EXPIRED), any(), containing("ولا تُعاد النقاط"),
        eq(Map.of("reservationId", r.id().toString())), eq(r.expiresAt()));
    assertEquals(0, expiry.run(), "a second run finds nothing");
    verify(notifier, times(1)).notify(any(), eq(Notifier.REWARD_EXPIRED), any(), any(), any(), any());
    assertEquals(3, stored(product).stock());
  }

  @Test
  void theLastDayIsStillCollectableUntilItEnds() {
    var r = reservation(member, product, Instant.parse("2026-09-18T10:00:00Z"));
    clock.now = r.expiresAt().minusSeconds(1);
    assertEquals(0, expiry.run());
    assertEquals(Status.READY, stored(r.id()).status());
    assertEquals(2, stored(product).stock());
  }

  @Test
  void deliveredAndCancelledReservationsAreNeverExpired() {
    var delivered = reservation(member, product, Instant.parse("2026-01-18T10:00:00Z"));
    var cancelled = reservation(member, product, Instant.parse("2026-01-18T11:00:00Z"));
    repository.markCancelled(cancelled.id(), START, actor, "x");
    db.reservations.put(delivered.id(), new Reservation(delivered.id(), delivered.requestId(), member, product.id(),
        "x", 500, "p", delivered.lastDay(), delivered.expiresAt(), Status.DELIVERED, delivered.createdAt(), null,
        START, actor, Method.QR, UUID.randomUUID(), null, null, null, null));

    assertEquals(0, expiry.run());
    assertEquals(2, stored(product).stock());
  }

  @Test
  void oneFailingReservationDoesNotStopTheOthers() {
    var bad = reservation(member, product, Instant.parse("2026-01-18T10:00:00Z"));
    var good = reservation(UUID.randomUUID(), product, Instant.parse("2026-01-19T10:00:00Z"));
    when(notifier.notify(eq(member), any(), any(), any(), any(), any())).thenThrow(new IllegalStateException("push down"));

    assertEquals(1, expiry.run());

    assertEquals(Status.READY, stored(bad.id()).status(), "the failed one rolled back and is picked up again");
    assertEquals(Status.EXPIRED, stored(good.id()).status());
    assertEquals(3, stored(product).stock());
  }

  @Test
  void aSwitchedOffJobDoesNothingWhenScheduled() {
    var off = new RewardExpiry(repository, locks, events, db.transactions(), clock, false);
    reservation(member, product, Instant.parse("2026-01-18T10:00:00Z"));
    off.scheduled();
    assertEquals(2, stored(product).stock());
  }

  // ---- reminders ----

  @Test
  void oneReminderThreeDaysBeforeTheLastDayAndNoSecond() {
    var r = reservation(member, product, Instant.parse("2026-09-18T10:00:00Z"));
    assertEquals(java.time.LocalDate.parse("2026-12-18"), r.lastDay());
    clock.now = Instant.parse("2026-12-14T20:59:00Z");
    assertEquals(0, reminders.run(), "the 14th in Damascus: four days before");
    clock.now = Instant.parse("2026-12-14T21:00:00Z");
    assertEquals(1, reminders.run());
    verify(notifier).notify(eq(member), eq(Notifier.REWARD_REMINDER), any(), containing("2026-12-18"),
        eq(Map.of("reservationId", r.id().toString())), eq(clock.now));
    clock.now = Instant.parse("2026-12-17T10:00:00Z");
    assertEquals(0, reminders.run());
    verify(notifier, times(1)).notify(any(), eq(Notifier.REWARD_REMINDER), any(), any(), any(), any());
    assertNotNull(stored(r.id()).reminderSentAt());
  }

  @Test
  void aMissedDayStillGetsTheReminderButNeverAfterTheDeadlineOrOnceClosed() {
    var late = reservation(member, product, Instant.parse("2026-09-18T10:00:00Z"));
    var closed = reservation(member, product, Instant.parse("2026-09-18T11:00:00Z"));
    repository.markCancelled(closed.id(), START, actor, "x");
    clock.now = Instant.parse("2026-12-17T10:00:00Z");
    assertEquals(1, reminders.run());
    assertNotNull(stored(late.id()).reminderSentAt());
    assertNull(stored(closed.id()).reminderSentAt());
    var gone = reservation(member, product, Instant.parse("2026-01-01T10:00:00Z"));
    assertEquals(0, reminders.run(), "past the deadline: expiry's business");
    assertNull(stored(gone.id()).reminderSentAt());
  }

  // ---- account deletion ----

  @Test
  void deletingAMemberClosesTheReadyReservationsReturnsThePiecesAndKeepsThePointsOut() {
    var other = UUID.randomUUID();
    var mine1 = reservation(member, product, START.minusSeconds(86_400));
    var mine2 = reservation(member, product, START.minusSeconds(80_000));
    var theirs = reservation(other, product, START.minusSeconds(70_000));
    var scanId = UUID.randomUUID();
    db.scans.put(scanId, new Scan(scanId, member, UUID.randomUUID(), Method.QR, actor, START, START.plusSeconds(300)));
    var usedScan = UUID.randomUUID();
    db.scans.put(usedScan, new Scan(usedScan, member, UUID.randomUUID(), Method.CARD, actor, START, START.plusSeconds(300)));
    var done = reservation(member, product, START.minusSeconds(60_000));
    db.reservations.put(done.id(), new Reservation(done.id(), done.requestId(), member, product.id(), "x", 500, "p",
        done.lastDay(), done.expiresAt(), Status.CANCELLED, done.createdAt(), null, null, null, null, null, null,
        START, actor, "اسم العضو في السبب"));
    var delivered = reservation(member, product, START.minusSeconds(50_000));
    db.reservations.put(delivered.id(), new Reservation(delivered.id(), delivered.requestId(), member, product.id(), "x",
        500, "p", delivered.lastDay(), delivered.expiresAt(), Status.DELIVERED, delivered.createdAt(), null, START,
        actor, Method.CARD, usedScan, null, null, null, null));

    tx(() -> erasure.eraseMember(member, START));

    assertEquals(Status.CANCELLED, stored(mine1.id()).status());
    assertNull(stored(mine1.id()).cancelledBy(), "closed by the system");
    assertEquals(Status.CANCELLED, stored(mine2.id()).status());
    assertEquals(Status.READY, stored(theirs.id()).status());
    assertEquals(4, stored(product).stock(), "two pieces returned");
    assertNull(stored(done.id()).cancelReason(), "administration's free text may name the member");
    assertEquals(Status.DELIVERED, stored(delivered.id()).status());
    assertFalse(db.scans.containsKey(scanId), "an unused scan goes");
    assertTrue(db.scans.containsKey(usedScan), "a scan a delivery refers to stays");
    verifyNoInteractions(notifier);
  }

  @Test
  void erasureMustJoinTheCallersTransaction() {
    assertThrows(IllegalStateException.class, () -> erasure.eraseMember(member, START));
  }

  private void tx(Runnable work) {
    db.transactions().executeWithoutResult(s -> work.run());
  }

  // ---- lock order and paging past failures ----

  @Test
  void expiringHoldsTheMemberBeforeTheReservationThenTheProductThenTheNotice() {
    var r = reservation(member, product, Instant.parse("2026-09-18T10:00:00Z"));
    clock.now = r.expiresAt();

    assertEquals(1, expiry.run());

    var order = inOrder(repository, members, erased, notifier);
    order.verify(repository).expired(any(), isNull(), eq(RewardExpiry.BATCH));
    order.verify(members).hold(member);
    order.verify(erased).erased(member);
    order.verify(repository).lockReservation(r.id());
    order.verify(repository).lockProduct(product.id());
    order.verify(notifier).notify(eq(member), eq(Notifier.REWARD_EXPIRED), any(), any(), any(), any());
  }

  @Test
  void remindingHoldsTheMemberBeforeTheReservationAndTheNotice() {
    var r = reservation(member, product, Instant.parse("2026-09-18T10:00:00Z"));
    clock.now = Instant.parse("2026-12-17T10:00:00Z");

    assertEquals(1, reminders.run());

    var order = inOrder(members, erased, repository, notifier);
    order.verify(members).hold(member);
    order.verify(erased).erased(member);
    order.verify(repository).lockReservation(r.id());
    order.verify(notifier).notify(eq(member), eq(Notifier.REWARD_REMINDER), any(), any(), any(), any());
  }

  @Test
  void aReservationOfAnErasedMemberIsLeftAlone() {
    var r = reservation(member, product, Instant.parse("2026-09-18T10:00:00Z"));
    clock.now = r.expiresAt();
    when(erased.erased(member)).thenReturn(true);

    assertEquals(0, expiry.run());

    verify(repository, never()).lockReservation(any());
    assertEquals(Status.READY, stored(r.id()).status());
  }

  @Test
  void aWholeBatchOfFailingReservationsDoesNotKeepTheLaterDueOnesFromExpiring() {
    var bad = UUID.randomUUID();
    var first = Instant.parse("2026-01-18T10:00:00Z");
    for (int i = 0; i < RewardExpiry.BATCH + 5; i++) reservation(bad, product, first.plusSeconds(i));
    var good = reservation(member, product, Instant.parse("2026-01-19T10:00:00Z"));
    when(notifier.notify(eq(bad), any(), any(), any(), any(), any())).thenThrow(new IllegalStateException("push down"));

    assertEquals(1, expiry.run());

    assertEquals(Status.EXPIRED, stored(good.id()).status());
    assertEquals(RewardExpiry.BATCH + 5, db.reservations.values().stream()
        .filter(r -> r.memberAccount().equals(bad) && r.status() == Status.READY).count(),
        "the failing ones rolled back and wait for the next run");
    assertEquals(0, db.reservations.values().stream().filter(r -> r.status() == Status.EXPIRED
        && r.memberAccount().equals(bad)).count());
  }

  @Test
  void aWholeBatchOfFailingRemindersDoesNotKeepTheLaterDueOnesFromBeingReminded() {
    var bad = UUID.randomUUID();
    var first = Instant.parse("2026-09-18T10:00:00Z");
    for (int i = 0; i < RewardReminders.BATCH + 5; i++) reservation(bad, product, first.plusSeconds(i));
    var good = reservation(member, product, Instant.parse("2026-09-19T10:00:00Z"));
    clock.now = Instant.parse("2026-12-17T10:00:00Z");
    when(notifier.notify(eq(bad), any(), any(), any(), any(), any())).thenThrow(new IllegalStateException("push down"));

    assertEquals(1, reminders.run());

    assertNotNull(stored(good.id()).reminderSentAt());
  }
}
