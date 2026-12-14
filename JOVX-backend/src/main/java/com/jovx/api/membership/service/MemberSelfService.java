package com.jovx.api.membership.service;

import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.*;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageStore;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/** The member's own use cases, and the public first-PIN claim with the physical card. */
@Service
@Profile("local-postgres")
public class MemberSelfService {
  /** One answer for an unknown card and a phone mismatch, so neither can be probed. */
  static final String CLAIM_REJECTED = "CARD_CLAIM_REJECTED";
  private static final SecureRandom RANDOM = new SecureRandom();
  private final MembershipRepository repository;
  private final FamilyAccountRepository families;
  private final MemberAccounts accounts;
  private final AccountDirectory directory;
  private final ActorAccess actors;
  private final ImageStore images;
  private final TransactionTemplate tx;
  private final Clock clock;

  public MemberSelfService(
      MembershipRepository repository, FamilyAccountRepository families, MemberAccounts accounts,
      AccountDirectory directory, ActorAccess actors, ImageStore images,
      @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.families = families; this.accounts = accounts; this.directory = directory;
    this.actors = actors; this.images = images; this.tx = tx; this.clock = clock;
  }

  /** A retry after a lost answer is ACCOUNT_ALREADY_CLAIMED. */
  public ClaimResult claim(ClaimRequest r) {
    // Input validation: before the card is read, so a weak PIN says nothing about the card or the phone.
    PinPolicy.requireAcceptableForCreation(r.pin());
    return tx.execute(s -> {
      String code = Terms.cardCode(r.cardCode());
      if (code == null) throw fail(Kind.INVALID, CLAIM_REJECTED);
      Card card = repository.cardByCodeForUpdate(code).orElseThrow(() -> fail(Kind.INVALID, CLAIM_REJECTED));
      if (card.member() == null || !accounts.phoneMatches(card.member(), r.phone()))
        throw fail(Kind.INVALID, CLAIM_REJECTED);
      if (card.status() == CardStatus.SUSPENDED) throw fail(Kind.CONFLICT, "CARD_SUSPENDED");
      if (!accounts.unclaimed(card.member())) throw fail(Kind.CONFLICT, "ACCOUNT_ALREADY_CLAIMED");
      var issued = accounts.claim(card.member(), r.pin());
      repository.event(card.member(), card.member(), "ACCOUNT_CLAIMED", clock.instant());
      return new ClaimResult(issued.map(IssuedRecoveryCode::recoveryCode).orElse(null));
    });
  }

  public List<PlanView> publicPlans() {
    return repository.plans(true).stream().map(PlanView::of).toList();
  }

  public MemberProfile profile(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      Member m = repository.member(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      var who = directory.summaries(List.of(actor)).get(actor);
      var card = repository.cardOf(actor);
      var plan = repository.plan(m.planId());
      Instant now = clock.instant();
      var state = Terms.state(now, m.expiresAt());
      boolean qr = state == MembershipState.ACTIVE && card.map(c -> c.status() == CardStatus.ASSIGNED).orElse(false);
      String avatar = repository.avatarKey(actor);
      // Newest first: what the member paid for the term that runs now (owner decision 2026-11-30).
      var paid = repository.payments(actor).stream().findFirst();
      return new MemberProfile(actor, m.memberNumber(), who == null ? "" : who.name(),
          plan.map(Plan::name).orElse(""), m.startsAt(), m.expiresAt(), state,
          card.map(c -> new MemberCardView(Terms.maskedCode(c.code()), c.status(), c.id(), c.assignedAt())).orElse(null),
          qr, who == null ? "" : who.phone(), repository.birthDate(actor),
          avatar == null ? null : images.publicUrl(avatar),
          who == null ? "" : who.status(), who == null ? null : who.createdAt(),
          repository.claimedAt(actor).orElse(null), Terms.daysRemaining(now, m.expiresAt()), m.planId(),
          plan.map(Plan::familySlots).orElse(0),
          paid.map(Payment::amount).orElse(null), paid.map(Payment::currency).orElse(null));
    });
  }

  /** The member may set, change or clear it any number of times; only real changes are audited. */
  public void changeBirthDate(UUID actor, UUID sid, BirthDateRequest r) {
    tx.executeWithoutResult(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      // The row lock orders concurrent writes, so the audit matches what was really stored.
      repository.memberForUpdate(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      Instant now = clock.instant();
      LocalDate birthDate = r.birthDate() == null ? null : calendarDate(r.birthDate());
      if (birthDate != null && !BirthDates.accepted(birthDate, now)) throw fail(Kind.INVALID, "BIRTH_DATE_INVALID");
      if (Objects.equals(birthDate, repository.birthDate(actor))) return;
      repository.updateBirthDate(actor, birthDate);
      repository.event(actor, actor, birthDate == null ? "BIRTH_DATE_CLEARED" : "BIRTH_DATE_CHANGED", now);
    });
  }

  /** The request pattern checks the shape; this rejects days that do not exist, such as 30 February. */
  private static LocalDate calendarDate(String text) {
    try {
      return LocalDate.parse(text);
    } catch (DateTimeParseException ex) {
      throw fail(Kind.INVALID, "INVALID_REQUEST");
    }
  }

  /**
   * A fresh 60-second QR token; any earlier unused token of the same person stops working. A family
   * account's token belongs to the holder's membership and card (owner decision 2026-11-30): it is refused
   * while the holder's term has ended or the card is suspended, and the sale it starts is recorded for the
   * family account while the points go to the holder.
   */
  public ScanToken scanToken(UUID actor, UUID sid, String role) {
    boolean family = FamilyAccessPolicy.ROLE.equals(role);
    if (!family && !"MEMBER".equals(role)) throw fail(Kind.FORBIDDEN, "FORBIDDEN");
    return tx.execute(s -> {
      final UUID holder;
      final Member m;
      if (family) {
        // The holder's membership before the family account's own row: the order in which the holder removes
        // the account, resets its PIN and is deleted. The other way round the two could wait on each other.
        holder = families.currentHolder(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
        m = repository.memberForUpdate(holder).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
        actors.requireRole(actor, sid, role);
        // Read again under the lock: a removal that held the membership first has committed by now.
        if (!families.currentHolder(actor).filter(holder::equals).isPresent())
          throw fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND");
      } else {
        actors.requireRole(actor, sid, role);
        holder = actor;
        m = repository.memberForUpdate(holder).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      }
      Instant now = clock.instant();
      if (Terms.state(now, m.expiresAt()) != MembershipState.ACTIVE) throw fail(Kind.CONFLICT, "MEMBERSHIP_EXPIRED");
      Card card = repository.cardOf(holder).filter(c -> c.status() == CardStatus.ASSIGNED)
          .orElseThrow(() -> fail(Kind.CONFLICT, "CARD_NOT_ACTIVE"));
      byte[] secret = new byte[32];
      RANDOM.nextBytes(secret);
      String token = "JX2." + Base64.getUrlEncoder().withoutPadding().encodeToString(secret);
      Instant expires = now.plus(com.jovx.api.membership.model.MembershipModels.SCAN_TOKEN_LIFETIME);
      repository.replaceScanToken(digest(token), holder, card.id(), now, expires, family ? actor : null);
      return new ScanToken(token, expires);
    });
  }

  static String digest(String token) {
    try {
      return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(token.getBytes(java.nio.charset.StandardCharsets.UTF_8)));
    } catch (java.security.NoSuchAlgorithmException ex) {
      throw new IllegalStateException(ex);
    }
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
