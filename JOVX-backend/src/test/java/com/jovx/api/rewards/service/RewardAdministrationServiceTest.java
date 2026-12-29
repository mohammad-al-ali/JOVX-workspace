package com.jovx.api.rewards.service;

import static com.jovx.api.common.i18n.TestTexts.containing;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.points.api.PointsCredits;
import com.jovx.api.rewards.InMemoryRewards;
import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.security.api.AdministrationAccess;
import java.io.ByteArrayOutputStream;
import java.time.Instant;
import java.util.*;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class RewardAdministrationServiceTest extends RewardsFixture {
  final AdministrationAccess admin = mock(AdministrationAccess.class);
  final PointsCredits points = mock(PointsCredits.class);
  final ObjectDeletions deletions = mock(ObjectDeletions.class);
  RewardAdministrationService service;

  @BeforeEach
  void aService() {
    service = new RewardAdministrationService(repository, admin, accounts, points, locks, views, events, images,
        new ImageProcessor(), deletions, db.transactions(), clock);
  }

  CreateRewardProductRequest create(String name, Integer months, String visibility) {
    return new CreateRewardProductRequest(UUID.randomUUID(), name, "  وصف  ", 500L, 7, " فرع دمشق ", months, visibility);
  }

  static byte[] png() throws Exception {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new java.awt.image.BufferedImage(40, 20, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  // ---- products ----

  @Test
  void aProductIsCreatedWithTheDefaultThreeMonthsAndAuditedAndRetriesReturnIt() {
    var request = create("  سماعة  ", null, "HIDDEN");

    var view = service.create(actor, session, request);

    assertEquals("سماعة", view.name());
    assertEquals("وصف", view.description());
    assertEquals("فرع دمشق", view.pickupPlace());
    assertEquals(3, view.pickupMonths());
    assertEquals(7, view.stock());
    assertEquals("HIDDEN", view.visibility());
    assertFalse(view.shown());
    assertNull(view.imageUrl());
    var again = service.create(actor, session, new CreateRewardProductRequest(request.requestId(), "x", null, 1L, 1, "y", 1, "PUBLISHED"));
    assertEquals(view.id(), again.id());
    assertEquals("سماعة", again.name(), "a retry changes nothing");
    assertEquals(1, db.products.size());
    assertEquals(1, db.audits.size());
    assertEquals(new InMemoryRewards.Audit(view.id(), null, actor, "PRODUCT_CREATED", null),
        db.audits.getFirst());
    verify(admin, atLeastOnce()).require(actor, session, "rewards.manage");
  }

  @Test
  void aCustomPickupDeadlineIsKept() {
    assertEquals(5, service.create(actor, session, create("a", 5, "PUBLISHED")).pickupMonths());
  }

  @Test
  void invalidProductsAreRefusedWithTheirOwnCodes() {
    fails(Kind.INVALID, "INVALID_REWARD_NAME", () -> service.create(actor, session, create("a\nb", null, "HIDDEN")));
    fails(Kind.INVALID, "INVALID_REWARD_NAME", () -> service.create(actor, session, create("x".repeat(121), null, "HIDDEN")));
    fails(Kind.INVALID, "INVALID_REWARD_VISIBILITY", () -> service.create(actor, session, create("a", null, "SHOWN")));
    fails(Kind.INVALID, "INVALID_REWARD_PRICE", () -> service.create(actor, session,
        new CreateRewardProductRequest(UUID.randomUUID(), "a", null, 0L, 1, "p", null, "HIDDEN")));
    fails(Kind.INVALID, "INVALID_REWARD_STOCK", () -> service.create(actor, session,
        new CreateRewardProductRequest(UUID.randomUUID(), "a", null, 5L, -1, "p", null, "HIDDEN")));
    fails(Kind.INVALID, "INVALID_PICKUP_PLACE", () -> service.create(actor, session,
        new CreateRewardProductRequest(UUID.randomUUID(), "a", null, 5L, 1, "  ", null, "HIDDEN")));
    fails(Kind.INVALID, "INVALID_PICKUP_MONTHS", () -> service.create(actor, session,
        new CreateRewardProductRequest(UUID.randomUUID(), "a", null, 5L, 1, "p", 0, "HIDDEN")));
    fails(Kind.INVALID, "INVALID_REWARD_DESCRIPTION", () -> service.create(actor, session,
        new CreateRewardProductRequest(UUID.randomUUID(), "a", "x".repeat(1001), 5L, 1, "p", null, "HIDDEN")));
    assertTrue(db.products.isEmpty());
  }

  @Test
  void editingReplacesTheFieldsAndAuditsAStockChangeWithOldAndNewValues() {
    var p = product("سماعة", 500, 7, Visibility.PUBLISHED);

    var view = service.update(actor, session, p.id(),
        new UpdateRewardProductRequest("سماعة 2", null, 800L, 12, 7, "مكان جديد", 6));

    assertEquals("سماعة 2", view.name());
    assertNull(view.description());
    assertEquals(800, view.pointsPrice());
    assertEquals(12, view.stock());
    assertEquals(6, view.pickupMonths());
    assertEquals("PUBLISHED", view.visibility());
    assertEquals(List.of("PRODUCT_UPDATED", "STOCK_CHANGED"), db.audits.stream().map(InMemoryRewards.Audit::action).toList());
    assertEquals("7>12", db.audits.get(1).detail());
    service.update(actor, session, p.id(), new UpdateRewardProductRequest("سماعة 2", null, 800L, 12, 12, "مكان جديد", 6));
    assertEquals(3, db.audits.size(), "an edit that leaves the stock alone records no stock change");
    fails(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND", () -> service.update(actor, session, UUID.randomUUID(),
        new UpdateRewardProductRequest("a", null, 1L, 1, 1, "p", 3)));
  }

  @Test
  void anEditFromAStaleStockIsRefusedAndAFreshOneGoesThrough() {
    var p = product("سماعة", 500, 5, Visibility.PUBLISHED);
    var edit = new UpdateRewardProductRequest("سماعة 2", null, 800L, 5, 5, "مكان جديد", 6);
    // Two members reserve while the administrator has the product open at stock 5.
    db.products.put(p.id(), new Product(p.id(), p.requestId(), p.name(), p.description(), null, p.pointsPrice(), 3,
        p.pickupPlace(), p.pickupMonths(), p.visibility(), p.createdBy(), p.createdAt(), p.updatedAt()));

    fails(Kind.CONFLICT, "REWARD_STOCK_CHANGED", () -> service.update(actor, session, p.id(), edit));

    assertEquals(3, stored(p).stock(), "nothing was saved");
    assertEquals("سماعة", stored(p).name());
    assertEquals(0, db.audits.size());
    var fresh = service.update(actor, session, p.id(), new UpdateRewardProductRequest("سماعة 2", null, 800L, 5, 3, "مكان جديد", 6));
    assertEquals(5, fresh.stock());
    assertEquals("3>5", db.audits.get(1).detail());
    fails(Kind.CONFLICT, "REWARD_STOCK_CHANGED", () -> service.update(actor, session, p.id(),
        new UpdateRewardProductRequest("x", null, 800L, 5, 3, "مكان جديد", 6)));
  }

  @Test
  void aStaleEditLeavesNoStockChangeEvenWhenOnlyTheNameChanges() {
    var p = product("سماعة", 500, 5, Visibility.PUBLISHED);
    fails(Kind.CONFLICT, "REWARD_STOCK_CHANGED", () -> service.update(actor, session, p.id(),
        new UpdateRewardProductRequest("اسم", null, 500L, 5, 4, "مكان", 3)));
    assertEquals("سماعة", stored(p).name());
  }

  @Test
  void showingAndHidingAreAuditedOnlyWhenTheyChangeSomething() {
    var p = product("سماعة", 500, 7, Visibility.PUBLISHED);

    assertEquals("HIDDEN", service.setVisibility(actor, session, p.id(), "HIDDEN").visibility());
    assertEquals("HIDDEN", service.setVisibility(actor, session, p.id(), "HIDDEN").visibility());
    assertTrue(service.setVisibility(actor, session, p.id(), "PUBLISHED").shown());

    assertEquals(List.of("PRODUCT_HIDDEN", "PRODUCT_SHOWN"), db.audits.stream().map(InMemoryRewards.Audit::action).toList());
    fails(Kind.INVALID, "INVALID_REWARD_VISIBILITY", () -> service.setVisibility(actor, session, p.id(), "x"));
    fails(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND", () -> service.setVisibility(actor, session, UUID.randomUUID(), "HIDDEN"));
  }

  @Test
  void theAdminListIncludesHiddenAndEmptyProductsAndFiltersByVisibility() {
    product("a", 1, 0, Visibility.PUBLISHED);
    product("b", 1, 5, Visibility.HIDDEN);
    assertEquals(2, service.products(actor, session, null, null, null, null).total());
    assertEquals(1, service.products(actor, session, "HIDDEN", null, null, null).total());
    fails(Kind.INVALID, "INVALID_QUERY", () -> service.products(actor, session, null, null, 0, 0));
  }

  @Test
  void aMissingPermissionStopsEveryCallBeforeAnyChange() {
    doThrow(new IllegalStateException("denied")).when(admin).require(any(), any(), any());
    assertThrows(IllegalStateException.class, () -> service.create(actor, session, create("a", null, "HIDDEN")));
    assertTrue(db.products.isEmpty());
    assertTrue(db.audits.isEmpty());
  }

  // ---- image ----

  @Test
  void theImageIsStoredAndTheOldOneScheduledForRemoval() throws Exception {
    var p = product("سماعة", 500, 7, Visibility.PUBLISHED);

    var first = service.uploadImage(actor, session, p.id(), png());
    assertTrue(first.imageUrl().startsWith("/api/v1/public/images/rewards/" + p.id() + "/"), first.imageUrl());
    var second = service.uploadImage(actor, session, p.id(), png());
    assertNotEquals(first.imageUrl(), second.imageUrl());

    verify(images, times(2)).put(startsWith("rewards/" + p.id() + "/"), any(), eq("image/jpeg"));
    verify(deletions, times(1)).schedule(any(), any());
    verify(deletions, times(1)).deleteNow(any());
    assertEquals(2, db.audits.stream().filter(a -> a.action().equals("PRODUCT_IMAGE_CHANGED")).count());
    fails(Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED", () -> service.uploadImage(actor, session, p.id(), "<html>".getBytes()));
    fails(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND", () -> service.uploadImage(actor, session, UUID.randomUUID(), png()));
    when(images.configured()).thenReturn(false);
    fails(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED", () -> service.uploadImage(actor, session, p.id(), png()));
  }

  @Test
  void aFailedStorageWriteCleansUpAndReportsIt() throws Exception {
    var p = product("سماعة", 500, 7, Visibility.PUBLISHED);
    doThrow(new RuntimeException("down")).when(images).put(any(), any(), any());
    fails(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED", () -> service.uploadImage(actor, session, p.id(), png()));
    verify(deletions).deleteNow(startsWith("rewards/"));
    assertNull(stored(p).imageKey());
  }

  // ---- cancellation ----

  @Test
  void cancellingReturnsThePointsAndThePieceAuditsAndNotifies() {
    var p = product("سماعة", 500, 2, Visibility.PUBLISHED);
    var r = reservation(member, p, START.minusSeconds(86_400));

    var view = service.cancel(actor, session, r.id(), "  طلب العضو  ");

    assertEquals("CANCELLED", view.status());
    assertEquals("طلب العضو", view.cancelReason());
    assertEquals(actor, view.cancelledById());
    assertEquals("موظف", view.cancelledByName());
    assertEquals("سارة", view.memberName());
    assertEquals("M-1001", view.memberNumber());
    assertEquals(START, view.cancelledAt());
    assertEquals(3, stored(p).stock());
    verify(points).credit(member, 500, "REWARD_CANCELLED", r.id(), START);
    assertEquals(new InMemoryRewards.Audit(p.id(), r.id(), actor, "RESERVATION_CANCELLED", null), db.audits.getFirst());
    verify(notifier).notify(eq(member), eq(Notifier.REWARD_CANCELLED), any(), containing("السبب: طلب العضو"),
        eq(Map.of("reservationId", r.id().toString())), eq(START));
  }

  @Test
  void theMemberReadsTheCancellationReasonAndOnlyForACancelledReservation() {
    var p = product("سماعة", 500, 2, Visibility.PUBLISHED);
    var r = reservation(member, p, START.minusSeconds(86_400));
    var other = reservation(member, p, START.minusSeconds(80_000));
    assertNull(views.member(stored(r.id())).cancelReason());

    service.cancel(actor, session, r.id(), "  طلب العضو  ");

    assertEquals("طلب العضو", views.member(stored(r.id())).cancelReason());
    assertNull(views.member(stored(other.id())).cancelReason());
    verify(notifier).notify(eq(member), eq(Notifier.REWARD_CANCELLED), any(), containing("«سماعة»"), any(), any());
  }

  @Test
  void aCancellationNeedsAReasonAndIsAppliedOnce() {
    var p = product("سماعة", 500, 2, Visibility.PUBLISHED);
    var r = reservation(member, p, START.minusSeconds(86_400));

    fails(Kind.INVALID, "INVALID_CANCEL_REASON", () -> service.cancel(actor, session, r.id(), "   "));
    fails(Kind.INVALID, "INVALID_CANCEL_REASON", () -> service.cancel(actor, session, r.id(), null));
    fails(Kind.INVALID, "INVALID_CANCEL_REASON", () -> service.cancel(actor, session, r.id(), "x".repeat(301)));
    assertEquals(Status.READY, stored(r.id()).status());

    service.cancel(actor, session, r.id(), "سبب");
    var again = service.cancel(actor, session, r.id(), "سبب آخر");

    assertEquals("سبب", again.cancelReason());
    verify(points, times(1)).credit(any(), anyLong(), any(), any(), any());
    assertEquals(3, stored(p).stock(), "the piece returned once");
    fails(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND", () -> service.cancel(actor, session, UUID.randomUUID(), "x"));
  }

  @Test
  void onlyAReadyReservationBeforeItsDeadlineCanBeCancelled() {
    var p = product("سماعة", 500, 2, Visibility.PUBLISHED);
    var delivered = reservation(member, p, START.minusSeconds(86_400));
    db.reservations.put(delivered.id(), new Reservation(delivered.id(), delivered.requestId(), member, p.id(), p.name(),
        500, p.pickupPlace(), delivered.lastDay(), delivered.expiresAt(), Status.DELIVERED, delivered.createdAt(), null,
        START, actor, Method.QR, UUID.randomUUID(), null, null, null, null));
    var expired = reservation(member, p, START.minusSeconds(86_400));
    db.reservations.put(expired.id(), new Reservation(expired.id(), expired.requestId(), member, p.id(), p.name(), 500,
        p.pickupPlace(), expired.lastDay(), expired.expiresAt(), Status.EXPIRED, expired.createdAt(), null, null, null,
        null, null, START, null, null, null));
    var late = reservation(member, p, Instant.parse("2026-01-01T10:00:00Z"));

    fails(Kind.CONFLICT, "REWARD_ALREADY_DELIVERED", () -> service.cancel(actor, session, delivered.id(), "x"));
    fails(Kind.CONFLICT, "REWARD_EXPIRED", () -> service.cancel(actor, session, expired.id(), "x"));
    fails(Kind.CONFLICT, "REWARD_DEADLINE_PASSED", () -> service.cancel(actor, session, late.id(), "x"));

    verifyNoInteractions(points);
    assertEquals(2, stored(p).stock());
  }

  @Test
  void aFailedCreditRollsTheCancellationBack() {
    var p = product("سماعة", 500, 2, Visibility.PUBLISHED);
    var r = reservation(member, p, START.minusSeconds(86_400));
    doThrow(new IllegalStateException("db down")).when(points).credit(any(), anyLong(), any(), any(), any());

    assertThrows(IllegalStateException.class, () -> service.cancel(actor, session, r.id(), "x"));

    assertEquals(Status.READY, stored(r.id()).status());
    assertEquals(2, stored(p).stock());
    assertTrue(db.audits.isEmpty());
  }

  // ---- the operations log ----

  @Test
  void theLogFiltersByStatusProductMemberSearchAndDeadlineDate() {
    var a = product("أ", 10, 5, Visibility.PUBLISHED);
    var b = product("ب", 10, 5, Visibility.PUBLISHED);
    var other = UUID.randomUUID();
    var r1 = reservation(member, a, START.minusSeconds(300));
    var r2 = reservation(other, b, START.minusSeconds(200));
    var r3 = reservation(member, b, START.minusSeconds(100));
    service.cancel(actor, session, r3.id(), "سبب");
    when(accounts.search("MEMBER", "سار", 50)).thenReturn(List.of(member));
    when(accounts.search("MEMBER", "لا أحد", 50)).thenReturn(List.of());

    assertEquals(List.of(r3.id(), r2.id(), r1.id()),
        service.reservations(actor, session, null, null, null, null, null, null, null, null).items().stream()
            .map(AdminReservationView::id).toList(), "newest first");
    assertEquals(1, service.reservations(actor, session, "CANCELLED", null, null, null, null, null, null, null).total());
    assertEquals(2, service.reservations(actor, session, null, b.id(), null, null, null, null, null, null).total());
    assertEquals(1, service.reservations(actor, session, null, null, other, null, null, null, null, null).total());
    assertEquals(2, service.reservations(actor, session, null, null, null, "سار", null, null, null, null).total());
    assertEquals(0, service.reservations(actor, session, null, null, null, "لا أحد", null, null, null, null).total());
    assertEquals(0, service.reservations(actor, session, null, null, other, "سار", null, null, null, null).total(),
        "member id and search both apply");
    assertEquals(3, service.reservations(actor, session, null, null, null, null, "2027-03-18", "2027-03-18", null, null).total());
    assertEquals(0, service.reservations(actor, session, null, null, null, null, "2027-03-19", null, null, null).total());
    assertEquals(0, service.reservations(actor, session, null, null, null, null, null, "2027-03-17", null, null).total());
    var page = service.reservations(actor, session, null, null, null, null, null, null, 1, 1);
    assertEquals(3, page.total());
    assertEquals(r2.id(), page.items().getFirst().id());
    fails(Kind.INVALID, "INVALID_REWARD_STATUS", () -> service.reservations(actor, session, "X", null, null, null, null, null, null, null));
    fails(Kind.INVALID, "INVALID_DATE_RANGE", () -> service.reservations(actor, session, null, null, null, null, "2027-13-01", null, null, null));
    fails(Kind.INVALID, "INVALID_DATE_RANGE", () -> service.reservations(actor, session, null, null, null, null, "2027-03-02", "2027-03-01", null, null));
    fails(Kind.INVALID, "INVALID_QUERY", () -> service.reservations(actor, session, null, null, null, null, null, null, 0, 101));
  }

  @Test
  void theLogShowsWhoDeliveredAndWhoCancelledAndWhy() {
    var p = product("سماعة", 500, 2, Visibility.PUBLISHED);
    var delivered = reservation(member, p, START.minusSeconds(86_400));
    var deliverer = UUID.randomUUID();
    db.reservations.put(delivered.id(), new Reservation(delivered.id(), delivered.requestId(), member, p.id(), p.name(),
        500, p.pickupPlace(), delivered.lastDay(), delivered.expiresAt(), Status.DELIVERED, delivered.createdAt(), null,
        START, deliverer, Method.CARD, UUID.randomUUID(), null, null, null, null));

    var view = service.reservation(actor, session, delivered.id());

    assertEquals(deliverer, view.deliveredById());
    assertEquals("موظف", view.deliveredByName());
    assertEquals("CARD", view.deliveryMethod());
    assertEquals(START, view.deliveredAt());
    assertNull(view.cancelReason());
    fails(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND", () -> service.reservation(actor, session, UUID.randomUUID()));
  }

  @Test
  void noDomainExceptionLeaksFromAnAuthorizedCallWithValidInput() {
    assertDoesNotThrow(() -> service.products(actor, session, null, null, null, null));
    assertDoesNotThrow(() -> service.reservations(actor, session, null, null, null, null, null, null, null, null));
    assertThrows(DomainException.class, () -> service.product(actor, session, UUID.randomUUID()));
  }

  // ---- lock order (RewardsRepository documents it) ----

  @Test
  void cancellingHoldsTheMemberBeforeTheReservationThenTheProductThenThePointsAndTheNotice() {
    var p = product("سماعة", 500, 2, Visibility.PUBLISHED);
    var r = reservation(member, p, START.minusSeconds(86_400));

    service.cancel(actor, session, r.id(), "سبب");

    var order = inOrder(admin, repository, members, erased, points, notifier);
    order.verify(admin).require(actor, session, "rewards.manage");
    order.verify(members).hold(member);
    order.verify(erased).erased(member);
    order.verify(repository).lockReservation(r.id());
    order.verify(repository).lockProduct(p.id());
    order.verify(points).credit(eq(member), eq(500L), any(), eq(r.id()), any());
    order.verify(notifier).notify(eq(member), eq(Notifier.REWARD_CANCELLED), any(), any(), any(), any());
  }

  @Test
  void aReadyReservationOfAnErasedMemberIsNotCancelledAndNoPointsAreCredited() {
    var p = product("سماعة", 500, 2, Visibility.PUBLISHED);
    var r = reservation(member, p, START.minusSeconds(86_400));
    when(erased.erased(member)).thenReturn(true);

    fails(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND", () -> service.cancel(actor, session, r.id(), "سبب"));

    verify(points, never()).credit(any(), anyLong(), any(), any(), any());
    assertEquals(Status.READY, stored(r.id()).status());
    assertEquals(2, stored(p).stock());
  }
}
