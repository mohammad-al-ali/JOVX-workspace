package com.jovx.api.rewards.service;

import static com.jovx.api.common.i18n.TestTexts.containing;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberStanding;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.points.api.PointsDebits;
import com.jovx.api.rewards.dto.RewardDtos.ReserveRequest;
import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.security.api.ActorAccess;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class RewardReservationServiceTest extends RewardsFixture {
  final ActorAccess actors = mock(ActorAccess.class);
  final MemberStanding standing = mock(MemberStanding.class);
  final PointsDebits points = mock(PointsDebits.class);
  RewardReservationService service;

  @BeforeEach
  void aMemberWithPoints() {
    service = new RewardReservationService(repository, actors, standing, members, points, views, events, db.transactions(), clock);
    when(standing.termActive(member)).thenReturn(true);
    when(standing.canTransact(member)).thenReturn(true);
    when(points.debit(any(), anyLong(), any(), any(), any())).thenReturn(true);
  }

  ReserveRequest ask(Product p) {
    return new ReserveRequest(UUID.randomUUID(), p.id());
  }

  @Test
  void reservingTakesOnePieceAndThePointsAndFreezesTheProductTerms() {
    var p = product("سماعة", 500, 3, Visibility.PUBLISHED);

    var view = service.reserve(member, session, "MEMBER", ask(p));

    assertEquals("READY", view.status());
    assertEquals(500, view.pointsPaid());
    assertEquals("سماعة", view.productName());
    assertEquals("فرع دمشق - الميدان", view.pickupPlace());
    assertEquals(LocalDate.parse("2027-03-18"), view.lastDay());
    assertEquals(java.time.Instant.parse("2027-03-18T21:00:00Z"), view.expiresAt());
    assertEquals(2, stored(p).stock());
    verify(actors).requireRole(member, session, "MEMBER");
    verify(points).debit(eq(member), eq(500L), eq("REWARD_RESERVED"), eq(view.id()), eq(START));
    verify(notifier).notify(eq(member), eq(Notifier.REWARD_RESERVED), any(), containing("فرع دمشق - الميدان"),
        eq(java.util.Map.of("reservationId", view.id().toString())), eq(START));
  }

  @Test
  void laterEditsOrHidingTheProductNeverChangeAReservation() {
    var p = product("سماعة", 500, 3, Visibility.PUBLISHED);
    var made = service.reserve(member, session, "MEMBER", ask(p));
    db.products.put(p.id(), new Product(p.id(), p.requestId(), "اسم جديد", null, null, 900, 10, "مكان آخر", 6,
        Visibility.HIDDEN, actor, p.createdAt(), START));

    var kept = stored(made.id());
    assertEquals("سماعة", kept.productName());
    assertEquals(500, kept.pointsPaid());
    assertEquals("فرع دمشق - الميدان", kept.pickupPlace());
    assertEquals(LocalDate.parse("2027-03-18"), kept.lastDay());
    assertEquals(Status.READY, kept.status());
    fails(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND", () -> service.reserve(member, session, "MEMBER", ask(p)));
  }

  @Test
  void aFamilyMemberIsRefusedWithItsOwnCodeAndNothingIsTouched() {
    var p = product("سماعة", 500, 3, Visibility.PUBLISHED);

    fails(Kind.FORBIDDEN, "REWARD_FAMILY_NOT_ALLOWED", () -> service.reserve(member, session, "FAMILY_MEMBER", ask(p)));

    assertEquals(3, stored(p).stock());
    assertTrue(db.reservations.isEmpty());
    verifyNoInteractions(points, notifier);
  }

  @Test
  void notEnoughPointsRollsBackTheReservationAndThePiece() {
    var p = product("سماعة", 500, 3, Visibility.PUBLISHED);
    when(points.debit(any(), anyLong(), any(), any(), any())).thenReturn(false);

    fails(Kind.CONFLICT, "INSUFFICIENT_POINTS", () -> service.reserve(member, session, "MEMBER", ask(p)));

    assertEquals(3, stored(p).stock());
    assertTrue(db.reservations.isEmpty());
    verifyNoInteractions(notifier);
  }

  @Test
  void refusedWithoutStockHiddenMissingEndedTermOrInactiveCard() {
    var none = product("نفد", 10, 0, Visibility.PUBLISHED);
    var hidden = product("مخفي", 10, 5, Visibility.HIDDEN);
    fails(Kind.CONFLICT, "REWARD_OUT_OF_STOCK", () -> service.reserve(member, session, "MEMBER", ask(none)));
    fails(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND", () -> service.reserve(member, session, "MEMBER", ask(hidden)));
    fails(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND",
        () -> service.reserve(member, session, "MEMBER", new ReserveRequest(UUID.randomUUID(), UUID.randomUUID())));

    var ok = product("متاح", 10, 5, Visibility.PUBLISHED);
    when(standing.canTransact(member)).thenReturn(false);
    fails(Kind.CONFLICT, "CARD_NOT_ACTIVE", () -> service.reserve(member, session, "MEMBER", ask(ok)));
    when(standing.termActive(member)).thenReturn(false);
    fails(Kind.CONFLICT, "MEMBERSHIP_EXPIRED", () -> service.reserve(member, session, "MEMBER", ask(ok)));

    assertEquals(5, stored(ok).stock());
    assertTrue(db.reservations.isEmpty());
    verifyNoInteractions(points);
  }

  @Test
  void aRetryWithTheSameRequestIdReturnsTheSameReservationAndChargesOnce() {
    var p = product("سماعة", 500, 3, Visibility.PUBLISHED);
    var request = ask(p);

    var first = service.reserve(member, session, "MEMBER", request);
    var again = service.reserve(member, session, "MEMBER", request);

    assertEquals(first.id(), again.id());
    assertEquals(1, db.reservations.size());
    assertEquals(2, stored(p).stock());
    verify(points, times(1)).debit(any(), anyLong(), any(), any(), any());
    verify(notifier, times(1)).notify(any(), eq(Notifier.REWARD_RESERVED), any(), any(), any(), any());
    var other = product("أخرى", 10, 5, Visibility.PUBLISHED);
    fails(Kind.CONFLICT, "REQUEST_ID_REUSED",
        () -> service.reserve(member, session, "MEMBER", new ReserveRequest(request.requestId(), other.id())));
  }

  @Test
  void thereIsNoLimitOnReservationsPerMember() {
    var p = product("سماعة", 5, 20, Visibility.PUBLISHED);
    for (int i = 0; i < 12; i++) service.reserve(member, session, "MEMBER", ask(p));
    assertEquals(12, db.reservations.size());
    assertEquals(8, stored(p).stock());
  }

  @Test
  void theLastPieceGoesToOneReservationOnly() {
    var p = product("سماعة", 5, 1, Visibility.PUBLISHED);
    service.reserve(member, session, "MEMBER", ask(p));
    fails(Kind.CONFLICT, "REWARD_OUT_OF_STOCK", () -> service.reserve(member, session, "MEMBER", ask(p)));
    assertEquals(0, stored(p).stock());
  }

  @Test
  void aMemberReadsOnlyOwnReservationsNewestFirstAndFiltered() {
    var p = product("سماعة", 5, 20, Visibility.PUBLISHED);
    var older = reservation(member, p, START.minusSeconds(7200));
    var newer = reservation(member, p, START.minusSeconds(60));
    reservation(UUID.randomUUID(), p, START.minusSeconds(10));

    var page = service.mine(member, session, null, null, null);

    assertEquals(2, page.total());
    assertEquals(newer.id(), page.items().get(0).id());
    assertEquals(older.id(), page.items().get(1).id());
    assertEquals(0, page.offset());
    assertEquals(20, page.limit());
    assertEquals(1, service.mine(member, session, null, 1, 5).items().size());
    assertEquals(0, service.mine(member, session, "DELIVERED", null, null).total());
    fails(Kind.INVALID, "INVALID_REWARD_STATUS", () -> service.mine(member, session, "OLD", null, null));
    fails(Kind.INVALID, "INVALID_QUERY", () -> service.mine(member, session, null, null, 101));
    fails(Kind.INVALID, "INVALID_QUERY", () -> service.mine(member, session, null, -1, null));
    verify(actors, atLeastOnce()).requireRole(member, session, "MEMBER");
  }

  // ---- lock order (RewardsRepository documents it) ----

  @Test
  void theMemberIsHeldBeforeTheAccountRowTheRequestTheProductAndThePoints() {
    var p = product("سماعة", 500, 3, Visibility.PUBLISHED);
    var request = ask(p);

    service.reserve(member, session, "MEMBER", request);

    var order = inOrder(members, actors, repository, points);
    order.verify(members).hold(member);
    order.verify(actors).requireRole(member, session, "MEMBER");
    order.verify(repository).lockRequest(request.requestId());
    order.verify(repository).lockProduct(p.id());
    order.verify(points).debit(eq(member), eq(500L), any(), any(), any());
  }

  @Test
  void aMemberWithoutAMembershipIsRefusedBeforeAnyRewardsRowIsTouched() {
    var p = product("سماعة", 500, 3, Visibility.PUBLISHED);
    when(members.hold(member)).thenReturn(false);

    fails(Kind.NOT_FOUND, "MEMBER_NOT_FOUND", () -> service.reserve(member, session, "MEMBER", ask(p)));

    verify(repository, never()).lockRequest(any());
    verify(repository, never()).lockProduct(any());
    assertEquals(3, stored(p).stock());
  }
}
