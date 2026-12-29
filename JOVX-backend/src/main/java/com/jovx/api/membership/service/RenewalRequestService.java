package com.jovx.api.membership.service;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.dto.MembershipDtos.RenewMembershipRequest;
import com.jovx.api.membership.dto.RenewalRequestDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.model.RenewalRequests.*;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.membership.repository.RenewalRequestRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AccountDirectory.AccountSummary;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import java.time.Clock;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The card holder's renewal request and its review by staff (owner decisions 2026-12-13, moved from Supabase
 * membership-renewal). The request is for the plan the member holds, at its price and duration. Approval records
 * the payment exactly like a direct renewal ({@link MembershipAdminService#renew}), with this request's id as the
 * payment's request id, so a retried approval cannot renew twice.
 */
@Service
@Profile("local-postgres")
public class RenewalRequestService {
  static final int PAGE = 30;
  static final int MAX_PAGE = 100;
  private final RenewalRequestRepository requests;
  private final MembershipRepository memberships;
  private final MembershipAdminService renewals;
  private final ActorAccess actors;
  private final AdministrationAccess access;
  private final AccountDirectory directory;
  private final AdminNotifier admins;
  private final TransactionTemplate tx;
  private final Clock clock;

  public RenewalRequestService(
      RenewalRequestRepository requests, MembershipRepository memberships, MembershipAdminService renewals,
      ActorAccess actors, AdministrationAccess access, AccountDirectory directory, AdminNotifier admins,
      @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock) {
    this.requests = requests; this.memberships = memberships; this.renewals = renewals; this.actors = actors;
    this.access = access; this.directory = directory; this.admins = admins; this.tx = tx; this.clock = clock;
  }

  // ---- the member ----

  public RenewalQuote quote(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      Member member = memberships.member(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      Plan plan = memberships.plan(member.planId()).orElseThrow(() -> fail(Kind.CONFLICT, "PLAN_UNAVAILABLE"));
      var current = requests.current(actor);
      boolean pending = current.map(r -> r.status() == RenewalStatus.PENDING).orElse(false);
      Instant preview = Terms.end(Terms.renewalStart(clock.instant(), member.expiresAt()), plan.durationMonths());
      return new RenewalQuote(plan.name(), plan.priceAmount(), plan.currency(), plan.durationMonths(),
          member.expiresAt(), preview, plan.active() && !pending, current.map(this::memberView).orElse(null));
    });
  }

  /** Idempotent by clientKey; while a request is pending, asking again returns it. */
  public RenewalRequestView request(UUID actor, UUID sid, CreateRenewalRequest r) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      Member member = memberships.memberForUpdate(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      var replay = requests.byClientKey(actor, r.clientKey());
      if (replay.isPresent()) return memberView(replay.get());
      var pending = requests.pending(actor);
      if (pending.isPresent()) return memberView(pending.get());
      Plan plan = memberships.plan(member.planId()).orElseThrow(() -> fail(Kind.CONFLICT, "PLAN_UNAVAILABLE"));
      if (!plan.active()) throw fail(Kind.CONFLICT, "PLAN_UNAVAILABLE");
      if (!member.expiresAt().equals(r.expectedExpiresAt()) || plan.priceAmount() != r.expectedPriceAmount())
        throw fail(Kind.CONFLICT, "RENEWAL_QUOTE_CHANGED");
      var request = new RenewalRequest(UUID.randomUUID(), r.clientKey(), actor, plan.id(), plan.priceAmount(),
          plan.currency(), plan.durationMonths(), member.expiresAt(), RenewalStatus.PENDING, clock.instant(),
          null, null, null, null);
      requests.insert(request);
      admins.toHolders(MembershipAdminService.PERMISSION, null, Notifier.ADMIN_RENEWAL_REQUESTED,
          LocalizedText.of("notification.admin.renewal-requested.title"),
          LocalizedText.of("notification.admin.renewal-requested.body"), Map.of("requestId", request.id().toString()),
          clock.instant());
      return memberView(request);
    });
  }

  // ---- staff ----

  public AdminRenewalRequestPage list(
      UUID actor, UUID sid, RenewalStatus status, String memberNumber, Integer offset, Integer limit) {
    int from = offset == null ? 0 : offset;
    int size = limit == null ? PAGE : limit;
    if (from < 0 || size < 1 || size > MAX_PAGE) throw fail(Kind.INVALID, "INVALID_REQUEST");
    String number = memberNumber == null || memberNumber.isBlank() ? null : memberNumber.strip();
    return tx.execute(s -> {
      access.require(actor, sid, MembershipAdminService.PERMISSION);
      var rows = requests.list(status == null ? RenewalStatus.PENDING : status, number, from, size + 1);
      boolean more = rows.size() > size;
      return new AdminRenewalRequestPage(adminViews(more ? rows.subList(0, size) : rows), more);
    });
  }

  /** Idempotent: approving an approved request returns it. */
  public AdminRenewalRequestView approve(UUID actor, UUID sid, UUID id, ApproveRenewalRequest r) {
    return tx.execute(s -> {
      access.require(actor, sid, MembershipAdminService.PERMISSION);
      RenewalRequest request = requests.forUpdate(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "RENEWAL_REQUEST_NOT_FOUND"));
      if (request.status() == RenewalStatus.APPROVED) return adminViews(List.of(request)).get(0);
      if (request.status() != RenewalStatus.PENDING) throw fail(Kind.CONFLICT, "RENEWAL_REQUEST_CLOSED");
      var result = renewals.renew(actor, sid, request.member(),
          new RenewMembershipRequest(request.id(), request.planId(), r.payment()));
      String reference = r.payment().reference() == null || r.payment().reference().isBlank()
          ? null : r.payment().reference().strip();
      requests.approve(id, actor, clock.instant(), reference, result.expiresAt());
      return adminViews(List.of(requests.forUpdate(id).orElseThrow())).get(0);
    });
  }

  /** Idempotent: rejecting a rejected request returns it. */
  public AdminRenewalRequestView reject(UUID actor, UUID sid, UUID id, RejectRenewalRequest r) {
    String note = r.note().strip();
    if (note.length() < 3) throw fail(Kind.INVALID, "REASON_REQUIRED");
    return tx.execute(s -> {
      access.require(actor, sid, MembershipAdminService.PERMISSION);
      RenewalRequest request = requests.forUpdate(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "RENEWAL_REQUEST_NOT_FOUND"));
      if (request.status() == RenewalStatus.REJECTED) return adminViews(List.of(request)).get(0);
      if (request.status() != RenewalStatus.PENDING) throw fail(Kind.CONFLICT, "RENEWAL_REQUEST_CLOSED");
      requests.reject(id, actor, clock.instant(), note);
      return adminViews(List.of(requests.forUpdate(id).orElseThrow())).get(0);
    });
  }

  // ---- views ----

  private RenewalRequestView memberView(RenewalRequest r) {
    return new RenewalRequestView(r.id(), r.status(), planName(r.planId(), new HashMap<>()), r.priceAmount(),
        r.currency(), r.durationMonths(), r.previousExpiresAt(), r.requestedAt(), r.reviewedAt(), r.reviewNote(),
        r.newExpiresAt());
  }

  private List<AdminRenewalRequestView> adminViews(List<RenewalRequest> rows) {
    if (rows.isEmpty()) return List.of();
    var people = new LinkedHashSet<UUID>();
    for (var r : rows) {
      people.add(r.member());
      if (r.reviewedBy() != null) people.add(r.reviewedBy());
    }
    Map<UUID, AccountSummary> who = directory.summaries(people);
    var members = new HashMap<UUID, Member>();
    for (var m : memberships.members(rows.stream().map(RenewalRequest::member).toList())) members.put(m.accountId(), m);
    var plans = new HashMap<UUID, String>();
    Instant now = clock.instant();
    var views = new ArrayList<AdminRenewalRequestView>();
    for (var r : rows) {
      var person = who.get(r.member());
      var member = members.get(r.member());
      var reviewer = r.reviewedBy() == null ? null : who.get(r.reviewedBy());
      Instant preview = r.status() == RenewalStatus.PENDING && member != null
          ? Terms.end(Terms.renewalStart(now, member.expiresAt()), r.durationMonths()) : null;
      var payment = r.status() == RenewalStatus.APPROVED ? memberships.paymentByRequest(r.id()) : Optional.<Payment>empty();
      views.add(new AdminRenewalRequestView(r.id(), r.status(), r.member(),
          member == null ? "" : member.memberNumber(), person == null ? "" : person.name(),
          person == null ? "" : person.phone(), planName(r.planId(), plans), r.priceAmount(), r.currency(),
          r.durationMonths(), r.previousExpiresAt(), preview, r.requestedAt(), r.reviewedAt(),
          reviewer == null ? null : reviewer.name(), r.reviewNote(), r.newExpiresAt(),
          payment.map(Payment::method).orElse(null), payment.map(Payment::amount).orElse(null)));
    }
    return views;
  }

  private String planName(UUID plan, Map<UUID, String> cache) {
    return cache.computeIfAbsent(plan, id -> memberships.plan(id).map(Plan::name).orElse(""));
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
