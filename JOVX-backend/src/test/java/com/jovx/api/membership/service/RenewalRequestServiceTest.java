package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.dto.RenewalRequestDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.model.RenewalRequests.*;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.membership.repository.RenewalRequestRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AccountDirectory.AccountSummary;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class RenewalRequestServiceTest {
  static final Instant NOW = Instant.parse("2026-12-13T10:00:00Z");
  static final Instant EXPIRES = Instant.parse("2027-01-15T10:00:00Z");
  final UUID member = UUID.randomUUID(), staff = UUID.randomUUID(), sid = UUID.randomUUID();
  final Plan plan = new Plan(UUID.randomUUID(), "سنوية", 190000, "SYP", 6, 2, true);
  final RenewalRequestRepository requests = mock(RenewalRequestRepository.class);
  final MembershipRepository memberships = mock(MembershipRepository.class);
  final MembershipAdminService renewals = mock(MembershipAdminService.class);
  final ActorAccess actors = mock(ActorAccess.class);
  final AdministrationAccess access = mock(AdministrationAccess.class);
  final AccountDirectory directory = mock(AccountDirectory.class);
  final AdminNotifier admins = mock(AdminNotifier.class);
  RenewalRequestService service;

  @BeforeEach
  void setUp() {
    service = new RenewalRequestService(requests, memberships, renewals, actors, access, directory, admins,
        new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
    var row = new Member(member, "JX-1042", plan.id(), Instant.parse("2026-07-15T10:00:00Z"), EXPIRES);
    when(memberships.member(member)).thenReturn(Optional.of(row));
    when(memberships.memberForUpdate(member)).thenReturn(Optional.of(row));
    when(memberships.members(any())).thenReturn(List.of(row));
    when(memberships.plan(plan.id())).thenReturn(Optional.of(plan));
    when(directory.summaries(any())).thenReturn(Map.of(
        member, new AccountSummary(member, "سارة", "+963944000111", "ACTIVE", NOW),
        staff, new AccountSummary(staff, "موظف", "+963944000222", "ACTIVE", NOW)));
  }

  RenewalRequest request(RenewalStatus status) {
    return new RenewalRequest(UUID.randomUUID(), UUID.randomUUID(), member, plan.id(), 190000, "SYP", 6, EXPIRES,
        status, NOW.minusSeconds(60), null, null, null, null);
  }

  static void assertCode(String code, Runnable call) {
    assertEquals(code, assertThrows(DomainException.class, call::run).code());
  }

  @Test
  void theQuoteIsTheMembersPlanAndPreviewsTheEndIfApprovedNow() {
    var quote = service.quote(member, sid);
    verify(actors).requireRole(member, sid, "MEMBER");
    assertEquals("سنوية", quote.planName());
    assertEquals(190000, quote.priceAmount());
    assertEquals(6, quote.durationMonths());
    assertEquals(EXPIRES, quote.expiresAt());
    assertEquals(Terms.end(EXPIRES, 6), quote.previewExpiresAt());
    assertTrue(quote.canRequest());
    assertNull(quote.request());
  }

  @Test
  void aPendingRequestOrAPlanNoLongerSoldStopsNewRequests() {
    var pending = request(RenewalStatus.PENDING);
    when(requests.current(member)).thenReturn(Optional.of(pending));
    var quote = service.quote(member, sid);
    assertFalse(quote.canRequest());
    assertEquals(pending.id(), quote.request().id());

    when(requests.current(member)).thenReturn(Optional.empty());
    when(memberships.plan(plan.id())).thenReturn(Optional.of(
        new Plan(plan.id(), plan.name(), plan.priceAmount(), plan.currency(), 6, 2, false)));
    assertFalse(service.quote(member, sid).canRequest());
  }

  @Test
  void aRequestRecordsThePlanAsTheMemberSawIt() {
    var key = UUID.randomUUID();
    var view = service.request(member, sid, new CreateRenewalRequest(key, EXPIRES, 190000L));
    verify(requests).insert(argThat(r -> r.clientKey().equals(key) && r.member().equals(member)
        && r.planId().equals(plan.id()) && r.priceAmount() == 190000 && r.durationMonths() == 6
        && r.previousExpiresAt().equals(EXPIRES) && r.status() == RenewalStatus.PENDING && r.requestedAt().equals(NOW)));
    assertEquals(RenewalStatus.PENDING, view.status());
    verifyNoInteractions(renewals);
  }

  @Test
  void aNewRequestTellsTheStaffWhoManageMembersButARetryDoesNot() {
    var view = service.request(member, sid, new CreateRenewalRequest(UUID.randomUUID(), EXPIRES, 190000L));
    verify(admins).toHolders(eq("member.manage"), isNull(), eq(Notifier.ADMIN_RENEWAL_REQUESTED), any(), any(),
        eq(Map.of("requestId", view.id().toString())), eq(NOW));

    reset(admins);
    var first = request(RenewalStatus.PENDING);
    when(requests.pending(member)).thenReturn(Optional.of(first));
    service.request(member, sid, new CreateRenewalRequest(UUID.randomUUID(), EXPIRES, 190000L));
    verifyNoInteractions(admins);
  }

  @Test
  void aRetryOrASecondRequestReturnsTheFirst() {
    var first = request(RenewalStatus.PENDING);
    when(requests.byClientKey(member, first.clientKey())).thenReturn(Optional.of(first));
    assertEquals(first.id(), service.request(member, sid, new CreateRenewalRequest(first.clientKey(), EXPIRES, 190000L)).id());
    when(requests.pending(member)).thenReturn(Optional.of(first));
    assertEquals(first.id(), service.request(member, sid, new CreateRenewalRequest(UUID.randomUUID(), EXPIRES, 190000L)).id());
    verify(requests, never()).insert(any());
  }

  @Test
  void aChangedQuoteOrAPlanNoLongerSoldIsRefused() {
    assertCode("RENEWAL_QUOTE_CHANGED",
        () -> service.request(member, sid, new CreateRenewalRequest(UUID.randomUUID(), EXPIRES.plusSeconds(1), 190000L)));
    assertCode("RENEWAL_QUOTE_CHANGED",
        () -> service.request(member, sid, new CreateRenewalRequest(UUID.randomUUID(), EXPIRES, 150000L)));
    when(memberships.plan(plan.id())).thenReturn(Optional.of(
        new Plan(plan.id(), plan.name(), plan.priceAmount(), plan.currency(), 6, 2, false)));
    assertCode("PLAN_UNAVAILABLE",
        () -> service.request(member, sid, new CreateRenewalRequest(UUID.randomUUID(), EXPIRES, 190000L)));
    verify(requests, never()).insert(any());
  }

  @Test
  void approvalRenewsWithTheRequestIdAndRecordsTheCollection() {
    var pending = request(RenewalStatus.PENDING);
    var renewed = Terms.end(EXPIRES, 6);
    var approved = new RenewalRequest(pending.id(), pending.clientKey(), member, plan.id(), 190000, "SYP", 6, EXPIRES,
        RenewalStatus.APPROVED, pending.requestedAt(), staff, NOW, "إيصال 12", renewed);
    when(requests.forUpdate(pending.id())).thenReturn(Optional.of(pending), Optional.of(approved));
    when(renewals.renew(eq(staff), eq(sid), eq(member), any()))
        .thenReturn(new MembershipTermResult(member, "JX-1042", renewed, null));
    var payment = new Payment(UUID.randomUUID(), pending.id(), member, plan.id(), PaymentKind.RENEWAL, 190000, "SYP",
        PaymentMethod.TRANSFER, "إيصال 12", EXPIRES, renewed, staff, NOW);
    when(memberships.paymentByRequest(pending.id())).thenReturn(Optional.of(payment));

    var view = service.approve(staff, sid, pending.id(),
        new ApproveRenewalRequest(new PaymentRequest(PaymentMethod.TRANSFER, " إيصال 12 ")));

    verify(access).require(staff, sid, "member.manage");
    verify(renewals).renew(staff, sid, member,
        new RenewMembershipRequest(pending.id(), plan.id(), new PaymentRequest(PaymentMethod.TRANSFER, " إيصال 12 ")));
    verify(requests).approve(pending.id(), staff, NOW, "إيصال 12", renewed);
    assertEquals(RenewalStatus.APPROVED, view.status());
    assertEquals("JX-1042", view.memberNumber());
    assertEquals("سارة", view.memberName());
    assertEquals("موظف", view.reviewedByName());
    assertEquals(PaymentMethod.TRANSFER, view.paymentMethod());
    assertEquals(190000L, view.paidAmount());
    assertEquals(renewed, view.newExpiresAt());
  }

  @Test
  void approvingTwiceRenewsOnceAndAClosedRequestIsRefused() {
    var approved = request(RenewalStatus.APPROVED);
    when(requests.forUpdate(approved.id())).thenReturn(Optional.of(approved));
    var pay = new ApproveRenewalRequest(new PaymentRequest(PaymentMethod.CASH, null));
    assertEquals(RenewalStatus.APPROVED, service.approve(staff, sid, approved.id(), pay).status());
    verifyNoInteractions(renewals);

    var rejected = request(RenewalStatus.REJECTED);
    when(requests.forUpdate(rejected.id())).thenReturn(Optional.of(rejected));
    assertCode("RENEWAL_REQUEST_CLOSED", () -> service.approve(staff, sid, rejected.id(), pay));
    assertCode("RENEWAL_REQUEST_NOT_FOUND", () -> service.approve(staff, sid, UUID.randomUUID(), pay));
  }

  @Test
  void rejectionNeedsAReasonAndClosesOnlyAPendingRequest() {
    var pending = request(RenewalStatus.PENDING);
    when(requests.forUpdate(pending.id())).thenReturn(Optional.of(pending));
    assertCode("REASON_REQUIRED", () -> service.reject(staff, sid, pending.id(), new RejectRenewalRequest("  ab  ")));
    service.reject(staff, sid, pending.id(), new RejectRenewalRequest("  لم يتم الدفع  "));
    verify(requests).reject(pending.id(), staff, NOW, "لم يتم الدفع");

    var approved = request(RenewalStatus.APPROVED);
    when(requests.forUpdate(approved.id())).thenReturn(Optional.of(approved));
    assertCode("RENEWAL_REQUEST_CLOSED", () -> service.reject(staff, sid, approved.id(), new RejectRenewalRequest("سبب")));
    verify(requests, times(1)).reject(any(), any(), any(), any());
  }

  @Test
  void theListPagesAndFiltersByTheWholeMemberNumber() {
    var rows = List.of(request(RenewalStatus.PENDING), request(RenewalStatus.PENDING), request(RenewalStatus.PENDING));
    when(requests.list(RenewalStatus.PENDING, "JX-1042", 0, 3)).thenReturn(rows);
    var page = service.list(staff, sid, null, " JX-1042 ", 0, 2);
    assertEquals(2, page.items().size());
    assertTrue(page.hasMore());
    assertEquals(Terms.end(Terms.renewalStart(NOW, EXPIRES), 6), page.items().get(0).previewExpiresAt());
    verify(access).require(staff, sid, "member.manage");

    assertCode("INVALID_REQUEST", () -> service.list(staff, sid, null, null, -1, null));
    assertCode("INVALID_REQUEST", () -> service.list(staff, sid, null, null, 0, 101));
  }
}
