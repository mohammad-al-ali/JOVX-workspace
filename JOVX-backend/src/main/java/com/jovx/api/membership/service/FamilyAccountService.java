package com.jovx.api.membership.service;

import com.jovx.api.catalog.api.ProductFavouriteErasure;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.FamilyPoints;
import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.notifications.api.NotificationErasure;
import com.jovx.api.partners.api.PartnerFavouriteErasure;
import com.jovx.api.ratings.api.RatingErasure;
import com.jovx.api.security.api.*;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The card holder's family accounts (owner decisions 2026-11-29): the holder creates each one with a
 * name, a phone and a PIN and hands it over, up to the plan's family slots, and removes it again. A family
 * account has no card: while the holder's term has ended or the card is suspended nobody in the household
 * gets a discount, and the accounts work again after the renewal without any step here.
 */
@Service
@Profile("local-postgres")
public class FamilyAccountService {
  /** Bounds how many phone numbers one holder can try: the answer tells whether a phone is registered. */
  static final int MAX_ADDITIONS = 10;
  static final Duration ADDITION_WINDOW = Duration.ofHours(24);
  static final String ADDED = "FAMILY_ACCOUNT_ADDED";
  static final String REMOVED = "FAMILY_ACCOUNT_REMOVED";
  static final String PIN_RESET = "FAMILY_ACCOUNT_PIN_RESET";

  private final MembershipRepository repository;
  private final FamilyAccountRepository families;
  private final FamilyAccounts accounts;
  private final AccountDirectory directory;
  private final ActorAccess actors;
  private final ActionLimits limits;
  private final NotificationErasure notifications;
  private final RatingErasure ratings;
  private final ProductFavouriteErasure favourites;
  private final PartnerFavouriteErasure partnerFavourites;
  private final FamilyPoints familyPoints;
  private final TransactionTemplate tx;
  private final Clock clock;

  public FamilyAccountService(
      MembershipRepository repository, FamilyAccountRepository families, FamilyAccounts accounts,
      AccountDirectory directory, ActorAccess actors, ActionLimits limits, NotificationErasure notifications,
      RatingErasure ratings, ProductFavouriteErasure favourites, PartnerFavouriteErasure partnerFavourites,
      FamilyPoints familyPoints,
      @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.families = families; this.accounts = accounts; this.directory = directory;
    this.actors = actors; this.limits = limits; this.notifications = notifications; this.ratings = ratings;
    this.favourites = favourites; this.partnerFavourites = partnerFavourites; this.familyPoints = familyPoints;
    this.tx = tx; this.clock = clock;
  }

  public FamilyOverview list(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      return overview(repository.member(actor).orElseThrow(FamilyAccountService::noMember));
    });
  }

  /** The holder's current accounts against the plan's slots. The caller owns the transaction and the check. */
  FamilyOverview overview(Member holder) {
    var current = families.current(holder.accountId());
    var people = directory.summaries(current.stream().map(FamilyAccount::accountId).toList());
    var earned = familyPoints.earnedFor(holder.accountId(), current.stream().map(FamilyAccount::accountId).toList());
    return new FamilyOverview(slots(holder), current.size(),
        current.stream().map(f -> view(f, people.get(f.accountId()), earned.getOrDefault(f.accountId(), 0L))).toList());
  }

  /**
   * Closes one family account of this holder, for the holder and for administration. The caller owns the
   * transaction, has checked who is asking and has locked the holder's membership row, which comes before the
   * family account's own row. False when the account was removed before; another holder's account is as
   * unknown as one that never existed.
   */
  boolean closeFor(UUID holder, UUID account, Instant now) {
    var found = families.find(account).filter(f -> f.holder().equals(holder))
        .orElseThrow(() -> fail(Kind.NOT_FOUND, "FAMILY_ACCOUNT_NOT_FOUND"));
    if (found.removedAt() != null) return false;
    close(account, now);
    return true;
  }

  /** The family account's own page: who it is and the state of the membership it uses. */
  public FamilyProfile profile(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, FamilyAccessPolicy.ROLE);
      var family = families.find(actor).filter(f -> f.removedAt() == null)
          .orElseThrow(() -> fail(Kind.NOT_FOUND, "FAMILY_ACCOUNT_NOT_FOUND"));
      Member holder = repository.member(family.holder()).orElseThrow(FamilyAccountService::noMember);
      var people = directory.summaries(List.of(actor, holder.accountId()));
      var me = people.get(actor);
      var owner = people.get(holder.accountId());
      Instant now = clock.instant();
      var state = Terms.state(now, holder.expiresAt());
      boolean qr = state == MembershipState.ACTIVE
          && repository.cardOf(holder.accountId()).map(c -> c.status() == CardStatus.ASSIGNED).orElse(false);
      return new FamilyProfile(actor, me == null ? "" : me.name(), me == null ? "" : me.phone(), family.createdAt(),
          owner == null ? "" : owner.name(), holder.memberNumber(),
          repository.plan(holder.planId()).map(Plan::name).orElse(""), holder.expiresAt(), state,
          Terms.daysRemaining(now, holder.expiresAt()), qr,
          familyPoints.earnedFor(holder.accountId(), List.of(actor)).getOrDefault(actor, 0L));
    });
  }

  /**
   * A retry with the same request id answers the account the first call created; the same id with
   * another phone is refused. Every call counts towards the daily limit, whatever its outcome.
   */
  public FamilyAccountView create(UUID actor, UUID sid, CreateFamilyAccountRequest r) {
    // Outside the transaction, so a refused attempt stays counted.
    long wait = limits.reserve("family-account:" + actor, MAX_ADDITIONS, ADDITION_WINDOW);
    if (wait > 0) throw DomainException.rateLimited("RATE_LIMITED", wait);
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      PinPolicy.requireAcceptableForCreation(r.pin());
      // The row lock orders two additions of one holder, so the slot count cannot be passed.
      Member holder = repository.memberForUpdate(actor).orElseThrow(FamilyAccountService::noMember);
      var earlier = families.byRequest(actor, r.requestId());
      if (earlier.isPresent()) {
        if (earlier.get().removedAt() != null || !accounts.phoneMatches(earlier.get().accountId(), r.phone()))
          throw fail(Kind.CONFLICT, "REQUEST_ID_REUSED");
        UUID known = earlier.get().accountId();
        return view(earlier.get(), directory.summaries(List.of(known)).get(known),
            familyPoints.earnedFor(actor, List.of(known)).getOrDefault(known, 0L));
      }
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      if (Terms.state(now, holder.expiresAt()) != MembershipState.ACTIVE) throw fail(Kind.CONFLICT, "MEMBERSHIP_EXPIRED");
      if (families.current(actor).size() >= slots(holder)) throw fail(Kind.CONFLICT, "FAMILY_SLOTS_FULL");
      final UUID account;
      try {
        account = accounts.create(r.name(), r.phone(), r.pin());
      } catch (FamilyAccounts.PhoneAlreadyRegistered ex) {
        throw fail(Kind.CONFLICT, "PHONE_ALREADY_REGISTERED");
      }
      var created = new FamilyAccount(account, actor, r.requestId(), now, null);
      families.insert(created);
      repository.event(actor, actor, ADDED, now);
      return view(created, directory.summaries(List.of(account)).get(account), 0);
    });
  }

  /**
   * The holder gives a family account a new PIN, for a forgotten one (owner decision 2026-11-30): the
   * account is signed out everywhere and its lockout ends.
   */
  public void resetPin(UUID actor, UUID sid, UUID account, FamilyPinRequest r) {
    tx.executeWithoutResult(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      PinPolicy.requireAcceptableForCreation(r.pin());
      repository.memberForUpdate(actor).orElseThrow(FamilyAccountService::noMember);
      families.find(account).filter(f -> f.holder().equals(actor) && f.removedAt() == null)
          .orElseThrow(() -> fail(Kind.NOT_FOUND, "FAMILY_ACCOUNT_NOT_FOUND"));
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      accounts.resetPin(account, r.pin(), now);
      repository.event(actor, actor, PIN_RESET, now);
    });
  }

  /** Closes the account for good and frees its slot. Removing it again changes nothing. */
  public void remove(UUID actor, UUID sid, UUID account) {
    tx.executeWithoutResult(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      repository.memberForUpdate(actor).orElseThrow(FamilyAccountService::noMember);
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      if (closeFor(actor, account, now)) repository.event(actor, actor, REMOVED, now);
    });
  }

  /**
   * Part of deleting the holder's account (owner decision 2026-11-29): every family account is closed with
   * it. The caller owns the transaction and has locked the holder's membership.
   */
  void closeAll(UUID holder, Instant now) {
    for (var f : families.current(holder)) close(f.accountId(), now);
  }

  /** Identity first, then what notifications keep for it: nothing new can be addressed to it afterwards. */
  private void close(UUID account, Instant now) {
    families.markRemoved(account, now);
    repository.dropScanTokensShownBy(account);
    repository.dropOfflineDevice(account);
    accounts.close(account, now);
    notifications.eraseAccount(account);
    // Its ratings carry its name, which is gone now (owner default 2026-12-04: erased with the account).
    ratings.eraseAccount(account);
    // Its product favourites go with it too.
    favourites.eraseAccount(account);
    // And its partner favourites.
    partnerFavourites.eraseAccount(account);
  }

  /** Always the current plan: after a renewal with fewer slots nothing is removed, but nothing can be added. */
  private int slots(Member holder) {
    return repository.plan(holder.planId()).map(Plan::familySlots).orElse(0);
  }

  private static FamilyAccountView view(FamilyAccount f, AccountDirectory.AccountSummary who, long pointsEarned) {
    return new FamilyAccountView(f.accountId(), who == null ? "" : who.name(), who == null ? "" : who.phone(),
        f.createdAt(), pointsEarned);
  }

  private static DomainException noMember() {
    return fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND");
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
