package com.jovx.api.membership.service;

import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.*;
import java.time.Clock;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.dao.DuplicateKeyException;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/** Administration use cases; every command re-checks member.manage inside its transaction. */
@Service
@Profile("local-postgres")
public class MembershipAdminService {
  static final String PERMISSION = "member.manage";
  /** The role key the security module gives member accounts. */
  private static final String MEMBER_ROLE = "MEMBER";
  /** Batch label of cards recorded at the moment of sale, without prior stock registration. */
  static final String DIRECT_SALE_BATCH = "بيع مباشر";
  private final MembershipRepository repository;
  private final AdministrationAccess access;
  private final MemberAccounts accounts;
  private final AccountDirectory directory;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final MembershipNotices notices;

  public MembershipAdminService(
      MembershipRepository repository, AdministrationAccess access, MemberAccounts accounts,
      AccountDirectory directory, @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock,
      MembershipNotices notices) {
    this.repository = repository; this.access = access; this.accounts = accounts;
    this.directory = directory; this.tx = tx; this.clock = clock; this.notices = notices;
  }

  // ---- plans ----

  public List<PlanView> plans(UUID actor, UUID sid) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      return repository.plans(false).stream().map(PlanView::of).toList();
    });
  }

  public PlanView createPlan(UUID actor, UUID sid, PlanRequest r) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var plan = plan(UUID.randomUUID(), r);
      try { repository.insertPlan(plan, clock.instant()); }
      catch (DuplicateKeyException ex) { throw fail(Kind.CONFLICT, "PLAN_NAME_EXISTS"); }
      return PlanView.of(plan);
    });
  }

  public PlanView updatePlan(UUID actor, UUID sid, UUID id, PlanRequest r) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var plan = plan(id, r);
      try { if (!repository.updatePlan(plan)) throw fail(Kind.NOT_FOUND, "PLAN_NOT_FOUND"); }
      catch (DuplicateKeyException ex) { throw fail(Kind.CONFLICT, "PLAN_NAME_EXISTS"); }
      return PlanView.of(plan);
    });
  }

  private static Plan plan(UUID id, PlanRequest r) {
    String name = r.name().strip().replaceAll("\\s+", " ");
    if (name.isEmpty()) throw fail(Kind.INVALID, "INVALID_REQUEST");
    return new Plan(id, name, r.priceAmount(), r.currency(), r.durationMonths(), r.familySlots(), r.active());
  }

  // ---- card stock ----

  public CardBatchResult registerCards(UUID actor, UUID sid, CardBatchRequest r) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      String batch = r.batchLabel().strip();
      if (batch.isEmpty()) throw fail(Kind.INVALID, "INVALID_REQUEST");
      var invalid = new ArrayList<String>();
      var existing = new ArrayList<String>();
      var seen = new LinkedHashSet<String>();
      int added = 0;
      Instant now = clock.instant();
      for (String raw : r.codes()) {
        String code = Terms.cardCode(raw);
        if (code == null) { if (raw != null && !raw.isBlank()) invalid.add(raw.strip()); continue; }
        if (!seen.add(code)) continue;
        if (repository.insertCard(code, batch, actor, now)) added++; else existing.add(code);
      }
      return new CardBatchResult(added, existing, invalid);
    });
  }

  public CardStock cards(UUID actor, UUID sid, CardStatus status, String query) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      return new CardStock(repository.cardCounts(),
          repository.cards(status, query, 200).stream().map(CardView::of).toList());
    });
  }

  // ---- sale and renewal ----

  public MembershipTermResult sell(UUID actor, UUID sid, SellMembershipRequest r) {
    // The code printed with the card. Hashing is slow, so it happens before any lock or connection is held.
    final PrintedRecoveryCode recovery;
    try { recovery = accounts.printedRecoveryCode(r.recoveryCode()); }
    catch (MemberAccounts.InvalidRecoveryCode ex) { throw fail(Kind.INVALID, "INVALID_RECOVERY_CODE"); }
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      String code = Terms.cardCode(r.cardCode());
      if (code == null) throw fail(Kind.INVALID, "INVALID_CARD_CODE");
      // Concurrent retries of one form wait here, then see the committed payment and replay it.
      repository.lockRequest(r.requestId());
      var replay = repository.paymentByRequest(r.requestId());
      if (replay.isPresent()) {
        var p = replay.get();
        boolean same = p.kind() == PaymentKind.SALE && p.planId().equals(r.planId())
            && p.method() == r.payment().method()
            && repository.cardOf(p.member()).map(c -> c.code().equals(code)).orElse(false)
            && accounts.phoneMatches(p.member(), r.phone())
            && accounts.recoveryCodeMatches(p.member(), r.recoveryCode());
        if (!same) throw fail(Kind.CONFLICT, "REQUEST_ID_REUSED");
        return replayed(p, PaymentKind.SALE);
      }
      Plan plan = activePlan(r.planId());
      Instant now = clock.instant();
      // Decision 69: a card not registered in stock is recorded at the moment of sale.
      // ON CONFLICT DO NOTHING + the row lock below keep concurrent sales of one card safe.
      repository.insertCard(code, DIRECT_SALE_BATCH, actor, now);
      Card card = repository.cardByCodeForUpdate(code).orElseThrow();
      if (card.status() != CardStatus.IN_STOCK) throw fail(Kind.CONFLICT, "CARD_NOT_AVAILABLE");
      final UUID member;
      try { member = accounts.createUnclaimed(r.name(), r.phone(), recovery); }
      catch (MemberAccounts.PhoneAlreadyRegistered ex) { throw fail(Kind.CONFLICT, "PHONE_ALREADY_REGISTERED"); }
      Instant expires = Terms.end(now, plan.durationMonths());
      String number = Terms.memberNumber(Long.parseLong(repository.nextMemberNumberValue()));
      repository.insertMember(new Member(member, number, plan.id(), now, expires), actor, now);
      repository.assignCard(card.id(), member, now);
      var payment = payment(r.requestId(), member, plan, PaymentKind.SALE, r.payment(), null, expires, actor, now);
      repository.insertPayment(payment);
      repository.event(member, actor, "MEMBERSHIP_SOLD", now);
      notices.sold(member, plan.name(), expires, now);
      return new MembershipTermResult(member, number, expires, view(payment, plan.name(), Map.of()));
    });
  }

  public MembershipTermResult renew(UUID actor, UUID sid, UUID memberId, RenewMembershipRequest r) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      repository.lockRequest(r.requestId());
      var replay = repository.paymentByRequest(r.requestId());
      if (replay.isPresent()) {
        var p = replay.get();
        // The same request id with a different member, plan or method is a different operation.
        if (!p.member().equals(memberId) || !p.planId().equals(r.planId()) || p.method() != r.payment().method())
          throw fail(Kind.CONFLICT, "REQUEST_ID_REUSED");
        return replayed(p, PaymentKind.RENEWAL);
      }
      repository.holdMember(memberId);
      Member member = repository.memberForUpdate(memberId).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      Plan plan = activePlan(r.planId());
      Instant now = clock.instant();
      Instant expires = Terms.end(Terms.renewalStart(now, member.expiresAt()), plan.durationMonths());
      repository.updateTerm(memberId, plan.id(), expires);
      var payment = payment(r.requestId(), memberId, plan, PaymentKind.RENEWAL, r.payment(), member.expiresAt(), expires, actor, now);
      repository.insertPayment(payment);
      repository.event(memberId, actor, "MEMBERSHIP_RENEWED", now);
      notices.renewed(memberId, plan.name(), expires, now);
      return new MembershipTermResult(memberId, member.memberNumber(), expires, view(payment, plan.name(), Map.of()));
    });
  }

  private MembershipTermResult replayed(Payment p, PaymentKind expected) {
    if (p.kind() != expected) throw fail(Kind.CONFLICT, "REQUEST_ID_REUSED");
    // A retry arriving after the account was deleted finds no member.
    Member m = repository.member(p.member()).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
    String planName = repository.plan(p.planId()).map(Plan::name).orElse("");
    return new MembershipTermResult(m.accountId(), m.memberNumber(), p.newExpiresAt(), view(p, planName, Map.of()));
  }

  private Plan activePlan(UUID id) {
    Plan plan = repository.plan(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "PLAN_NOT_FOUND"));
    if (!plan.active()) throw fail(Kind.CONFLICT, "PLAN_INACTIVE");
    return plan;
  }

  /** The amount is the plan's price at the time of payment; the seller does not type it. */
  private static Payment payment(UUID request, UUID member, Plan plan, PaymentKind kind, PaymentRequest r,
      Instant previous, Instant expires, UUID actor, Instant now) {
    String reference = r.reference() == null || r.reference().isBlank() ? null : r.reference().strip();
    return new Payment(UUID.randomUUID(), request, member, plan.id(), kind, plan.priceAmount(), plan.currency(),
        r.method(), reference, previous, expires, actor, now);
  }

  // ---- card suspension and PIN reset ----

  public void suspendCard(UUID actor, UUID sid, UUID memberId) {
    tx.executeWithoutResult(s -> {
      access.require(actor, sid, PERMISSION);
      repository.memberForUpdate(memberId).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      Instant now = clock.instant();
      if (!repository.suspendCard(memberId, now)) throw fail(Kind.CONFLICT, "CARD_NOT_ACTIVE");
      repository.dropScanTokens(memberId);
      repository.dropOfflineDevices(memberId);
      repository.event(memberId, actor, "CARD_SUSPENDED", now);
    });
  }

  public void resetPin(UUID actor, UUID sid, UUID memberId, String pin) {
    tx.executeWithoutResult(s -> {
      access.require(actor, sid, PERMISSION);
      // Before the row locks: this and a deletion lock the member and account rows in opposite order.
      repository.holdMember(memberId);
      repository.memberForUpdate(memberId).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      accounts.resetPin(memberId, pin);
      repository.event(memberId, actor, "PIN_RESET", clock.instant());
    });
  }

  // ---- reads ----

  /** Rows a page returns when the caller does not ask (what the unpaged list returned before paging existed). */
  public static final int DEFAULT_PAGE = 50;
  /** The most rows one page may hold, as for the partners list. */
  public static final int MAX_PAGE = 100;
  /** Only members with a card can have these (an IN_STOCK card has no member). */
  private static final Set<CardStatus> MEMBER_CARD_STATUSES = EnumSet.of(CardStatus.ASSIGNED, CardStatus.SUSPENDED);

  /**
   * One page of members, newest first. Search text, membership state, activation, card status and plan combine
   * with AND and are applied by the database over the whole member base, so a page is a slice of the filtered
   * set, never a filtered slice. Name and phone live in the security module: its matching accounts (and, for the
   * activation filter, its pending accounts) come back as id sets that the member query then intersects with.
   */
  public List<MemberSummary> search(UUID actor, UUID sid, MemberListFilter criteria, int offset, int limit) {
    if (offset < 0 || limit < 1 || limit > MAX_PAGE) throw fail(Kind.INVALID, "INVALID_REQUEST");
    if (criteria.cardStatus() != null && !MEMBER_CARD_STATUSES.contains(criteria.cardStatus()))
      throw fail(Kind.INVALID, "INVALID_REQUEST");
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      Instant now = clock.instant();
      String text = criteria.query() == null || criteria.query().isBlank() ? null : criteria.query().strip();
      var filter = new MemberFilter(
          text == null ? null : numberPart(text),
          text == null ? null : directory.searchAll(MEMBER_ROLE, text),
          criteria.state(), now, criteria.planId(), criteria.cardStatus(), criteria.activated(),
          criteria.activated() == null ? null : directory.pending(MEMBER_ROLE));
      var found = repository.memberPage(filter, offset, limit);
      var ids = found.stream().map(Member::accountId).toList();
      var people = directory.summaries(ids);
      var cards = repository.cardsOf(ids);
      var plans = planNames();
      return found.stream().map(m -> {
        var who = people.get(m.accountId());
        var card = cards.get(m.accountId());
        return new MemberSummary(m.accountId(), m.memberNumber(), who == null ? "" : who.name(),
            who == null ? "" : who.phone(), plans.getOrDefault(m.planId(), ""), m.expiresAt(),
            Terms.state(now, m.expiresAt()), who != null && !"PENDING".equals(who.status()),
            card == null ? null : card.status());
      }).toList();
    });
  }

  /** The characters a member number is made of; null when the text has none (a name in Arabic, say). */
  private static String numberPart(String text) {
    String part = text.replaceAll("[^A-Za-z0-9-]", "");
    return part.isEmpty() ? null : part;
  }

  public MemberDetail detail(UUID actor, UUID sid, UUID memberId) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      Member m = repository.member(memberId).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      var payments = repository.payments(memberId);
      var people = new HashSet<UUID>();
      people.add(memberId);
      payments.forEach(p -> people.add(p.recordedBy()));
      var names = directory.summaries(people);
      var who = names.get(memberId);
      var plans = planNames();
      return new MemberDetail(m.accountId(), m.memberNumber(), who == null ? "" : who.name(),
          who == null ? "" : who.phone(), m.planId(), plans.getOrDefault(m.planId(), ""), m.startsAt(), m.expiresAt(),
          Terms.state(clock.instant(), m.expiresAt()), who != null && !"PENDING".equals(who.status()),
          repository.cardOf(memberId).map(CardView::of).orElse(null),
          payments.stream().map(p -> view(p, plans.getOrDefault(p.planId(), ""), names)).toList());
    });
  }

  private Map<UUID, String> planNames() {
    var result = new HashMap<UUID, String>();
    repository.plans(false).forEach(p -> result.put(p.id(), p.name()));
    return result;
  }

  private static PaymentView view(Payment p, String planName, Map<UUID, AccountDirectory.AccountSummary> names) {
    var by = names.get(p.recordedBy());
    return new PaymentView(p.id(), p.kind(), planName, p.amount(), p.currency(), p.method(), p.reference(),
        p.previousExpiresAt(), p.newExpiresAt(), p.recordedBy(), by == null ? null : by.name(), p.createdAt());
  }

  private static DomainException fail(Kind status, String code) {
    return new DomainException(status, code);
  }
}
