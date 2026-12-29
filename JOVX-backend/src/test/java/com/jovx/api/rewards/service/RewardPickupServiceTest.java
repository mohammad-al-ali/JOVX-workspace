package com.jovx.api.rewards.service;

import static com.jovx.api.common.i18n.TestTexts.containing;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberScans;
import com.jovx.api.membership.api.MemberScans.ScannedMember;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.rewards.InMemoryRewards;
import com.jovx.api.rewards.dto.RewardDtos.PickupScanRequest;
import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class RewardPickupServiceTest extends RewardsFixture {
  static final String QR = "JX2.abc", OFFLINE = "JX3.abc", CARD = "CARD-1";
  final AdministrationAccess admin = mock(AdministrationAccess.class);
  final MemberScans scans = mock(MemberScans.class);
  final UUID cardId = UUID.randomUUID();
  RewardPickupService service;
  Product product;

  ScannedMember holder(boolean term, boolean card) {
    return new ScannedMember(member, cardId, "M-1001", "****1234", term, card);
  }

  @BeforeEach
  void aScannableMember() {
    service = new RewardPickupService(repository, admin, scans, locks, accounts, events, views, db.transactions(), clock);
    when(scans.consumeQr(any(), any())).thenReturn(Optional.empty());
    when(scans.consumeQr(eq(QR), any())).thenReturn(Optional.of(holder(true, true)));
    when(scans.consumeQr(eq(OFFLINE), any())).thenReturn(Optional.of(holder(true, true)));
    when(scans.byCard(CARD)).thenReturn(Optional.of(holder(true, true)));
    when(scans.holdForSale(cardId)).thenReturn(Optional.of(holder(true, true)));
    product = product("سماعة", 500, 2, Visibility.PUBLISHED);
  }

  @Test
  void aScanOfTheAppCodeListsTheMembersCollectableReservationsOnly() {
    var soon = reservation(member, product, START.minusSeconds(86_400));
    var late = reservation(member, product, Instant.parse("2026-01-01T10:00:00Z"));
    var closed = reservation(member, product, START.minusSeconds(10));
    repository.markCancelled(closed.id(), START, actor, "x");
    reservation(UUID.randomUUID(), product, START.minusSeconds(10));

    var view = service.scan(actor, session, new PickupScanRequest("  " + QR + " "));

    assertEquals("QR", view.method());
    assertEquals(START.plus(Duration.ofMinutes(5)), view.expiresAt());
    assertEquals("سارة", view.member().name());
    assertEquals("M-1001", view.member().memberNumber());
    assertEquals("****1234", view.member().maskedCard());
    assertEquals(1, view.reservations().size());
    assertEquals(soon.id(), view.reservations().getFirst().id());
    assertNotEquals(late.id(), view.reservations().getFirst().id());
    verify(admin).require(actor, session, "rewards.handover");
    assertEquals(actor, db.scans.get(view.scanId()).scannedBy());
    assertEquals(member, db.scans.get(view.scanId()).memberAccount());
  }

  @Test
  void theOfflineCodeAndThePrintedCardWorkToo() {
    assertEquals("QR", service.scan(actor, session, new PickupScanRequest(OFFLINE)).method());
    assertEquals("CARD", service.scan(actor, session, new PickupScanRequest(CARD)).method());
    verify(scans).holdForSale(cardId);
  }

  @Test
  void unknownOrUsedCodesAndUnknownCardsAreOneAnswer() {
    fails(Kind.INVALID, "MEMBER_SCAN_INVALID", () -> service.scan(actor, session, new PickupScanRequest("JX2.gone")));
    fails(Kind.INVALID, "MEMBER_SCAN_INVALID", () -> service.scan(actor, session, new PickupScanRequest("NOCARD")));
    assertTrue(db.scans.isEmpty());
  }

  @Test
  void aCodeFromAFamilyAccountIsRefused() {
    when(scans.consumeQr(eq(QR), any())).thenReturn(Optional.of(holder(true, true).presentedBy(UUID.randomUUID())));
    fails(Kind.FORBIDDEN, "REWARD_FAMILY_CODE_NOT_ALLOWED", () -> service.scan(actor, session, new PickupScanRequest(QR)));
    assertTrue(db.scans.isEmpty());
  }

  @Test
  void anEndedTermOrAnInactiveCardCannotCollect() {
    when(scans.consumeQr(eq(QR), any())).thenReturn(Optional.of(holder(false, true)));
    fails(Kind.CONFLICT, "MEMBERSHIP_EXPIRED", () -> service.scan(actor, session, new PickupScanRequest(QR)));
    when(scans.consumeQr(eq(QR), any())).thenReturn(Optional.of(holder(true, false)));
    fails(Kind.CONFLICT, "CARD_NOT_ACTIVE", () -> service.scan(actor, session, new PickupScanRequest(QR)));
    assertTrue(db.scans.isEmpty());
  }

  UUID scanned() {
    return service.scan(actor, session, new PickupScanRequest(QR)).scanId();
  }

  @Test
  void deliveringClosesTheReservationWithWhoWhenAndHowAndChangesNoStockOrPoints() {
    var r = reservation(member, product, START.minusSeconds(86_400));
    var scan = scanned();
    clock.now = START.plusSeconds(60);

    var view = service.deliver(actor, session, scan, r.id());

    assertEquals("DELIVERED", view.status());
    assertEquals(actor, view.deliveredById());
    assertEquals("QR", view.deliveryMethod());
    assertEquals(START.plusSeconds(60), view.deliveredAt());
    assertEquals(2, stored(product).stock());
    var kept = stored(r.id());
    assertEquals(Status.DELIVERED, kept.status());
    assertEquals(scan, kept.deliveryScanId());
    assertEquals(new InMemoryRewards.Audit(product.id(), r.id(), actor, "RESERVATION_DELIVERED", "QR"),
        db.audits.getFirst());
    verify(notifier).notify(eq(member), eq(Notifier.REWARD_DELIVERED), any(), containing("سماعة"),
        eq(Map.of("reservationId", r.id().toString())), eq(START.plusSeconds(60)));
  }

  @Test
  void aPrintedCardDeliveryIsRecordedAsCard() {
    var r = reservation(member, product, START.minusSeconds(86_400));
    var scan = service.scan(actor, session, new PickupScanRequest(CARD)).scanId();
    assertEquals("CARD", service.deliver(actor, session, scan, r.id()).deliveryMethod());
  }

  @Test
  void deliveringTwiceIsImpossibleButARetryOfTheSameDeliveryIsAnswered() {
    var r = reservation(member, product, START.minusSeconds(86_400));
    var scan = scanned();
    service.deliver(actor, session, scan, r.id());

    assertEquals("DELIVERED", service.deliver(actor, session, scan, r.id()).status());
    verify(notifier, times(1)).notify(any(), eq(Notifier.REWARD_DELIVERED), any(), any(), any(), any());

    var second = scanned();
    fails(Kind.CONFLICT, "REWARD_ALREADY_DELIVERED", () -> service.deliver(actor, session, second, r.id()));
    assertEquals(scan, stored(r.id()).deliveryScanId());
  }

  @Test
  void oneScanCanDeliverSeveralOfTheMembersReservations() {
    var a = reservation(member, product, START.minusSeconds(86_400));
    var b = reservation(member, product, START.minusSeconds(80_000));
    var scan = scanned();
    service.deliver(actor, session, scan, a.id());
    service.deliver(actor, session, scan, b.id());
    assertEquals(Status.DELIVERED, stored(b.id()).status());
  }

  @Test
  void aDeliveryNeedsARecentScanOfThatMemberByTheSameStaffAccount() {
    var r = reservation(member, product, START.minusSeconds(86_400));
    var other = reservation(UUID.randomUUID(), product, START.minusSeconds(86_400));
    var scan = scanned();

    fails(Kind.NOT_FOUND, "SCAN_NOT_FOUND", () -> service.deliver(actor, session, UUID.randomUUID(), r.id()));
    fails(Kind.NOT_FOUND, "SCAN_NOT_FOUND", () -> service.deliver(UUID.randomUUID(), session, scan, r.id()));
    fails(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND", () -> service.deliver(actor, session, scan, other.id()));
    fails(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND", () -> service.deliver(actor, session, scan, UUID.randomUUID()));
    clock.now = START.plus(Duration.ofMinutes(5));
    fails(Kind.CONFLICT, "SCAN_EXPIRED", () -> service.deliver(actor, session, scan, r.id()));
    assertEquals(Status.READY, stored(r.id()).status());
    assertEquals(Status.READY, stored(other.id()).status());
  }

  @Test
  void aReservationPastItsDeadlineIsRefusedEvenIfTheJobHasNotRun() {
    var madeAt = Instant.parse("2026-09-01T10:00:00Z");
    var r = reservation(member, product, madeAt);
    clock.now = r.expiresAt().minusSeconds(60);
    var scan = scanned();
    clock.now = r.expiresAt();
    // The scan is still fresh? No: only the deadline is under test, so keep the scan window open.
    db.scans.put(scan, new Scan(scan, member, cardId, Method.QR, actor, clock.now.minusSeconds(10), clock.now.plusSeconds(290)));

    fails(Kind.CONFLICT, "REWARD_DEADLINE_PASSED", () -> service.deliver(actor, session, scan, r.id()));

    assertEquals(Status.READY, stored(r.id()).status());
    verifyNoInteractions(notifier);
  }

  @Test
  void aMemberWhoLostTheirTermOrCardAfterTheScanCannotCollect() {
    var r = reservation(member, product, START.minusSeconds(86_400));
    var scan = scanned();
    when(scans.holdForSale(cardId)).thenReturn(Optional.of(holder(false, true)));
    fails(Kind.CONFLICT, "MEMBERSHIP_EXPIRED", () -> service.deliver(actor, session, scan, r.id()));
    when(scans.holdForSale(cardId)).thenReturn(Optional.of(holder(true, false)));
    fails(Kind.CONFLICT, "CARD_NOT_ACTIVE", () -> service.deliver(actor, session, scan, r.id()));
    when(scans.holdForSale(cardId)).thenReturn(Optional.empty());
    fails(Kind.CONFLICT, "CARD_NOT_ACTIVE", () -> service.deliver(actor, session, scan, r.id()));
    assertEquals(Status.READY, stored(r.id()).status());
  }

  @Test
  void cancelledAndExpiredReservationsCannotBeDelivered() {
    var cancelled = reservation(member, product, START.minusSeconds(86_400));
    var expired = reservation(member, product, START.minusSeconds(86_000));
    var scan = scanned();
    repository.markCancelled(cancelled.id(), START, actor, "x");
    repository.markExpired(expired.id(), START);
    fails(Kind.CONFLICT, "REWARD_CANCELLED", () -> service.deliver(actor, session, scan, cancelled.id()));
    fails(Kind.CONFLICT, "REWARD_EXPIRED", () -> service.deliver(actor, session, scan, expired.id()));
  }

  // ---- lock order (RewardsRepository documents it) ----

  @Test
  void deliveringHoldsTheMemberBeforeItLocksTheReservationAndNeverLocksTheScan() {
    var r = reservation(member, product, START.minusSeconds(86_400));
    var scan = scanned();
    clearInvocations(repository, scans, erased);

    service.deliver(actor, session, scan, r.id());

    var order = inOrder(repository, scans, erased, notifier);
    order.verify(repository).scan(scan);
    order.verify(scans).holdForSale(cardId);
    order.verify(erased).erased(member);
    order.verify(repository).lockReservation(r.id());
    order.verify(repository).markDelivered(eq(r.id()), any(), eq(actor), any(), eq(scan));
    order.verify(notifier).notify(eq(member), eq(Notifier.REWARD_DELIVERED), any(), any(), any(), any());
  }
}
