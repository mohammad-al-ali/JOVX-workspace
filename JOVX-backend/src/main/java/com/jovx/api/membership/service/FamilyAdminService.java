package com.jovx.api.membership.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.dto.MembershipDtos.FamilyOverview;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.security.api.ErasedAccounts;
import java.time.Clock;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Administration's side of family accounts (owner decisions 2026-11-30): staff holding member.manage see a
 * member's current family accounts and may remove one, which is the remedy when a holder registered a phone
 * that is not the family's. The removal is the holder's own removal, recorded with the staff actor and an
 * optional reason, and the holder is told.
 */
@Service
@Profile("local-postgres")
public class FamilyAdminService {
  private final MembershipRepository repository;
  private final FamilyAccountService families;
  private final AdministrationAccess access;
  private final ErasedAccounts erased;
  private final MembershipNotices notices;
  private final TransactionTemplate tx;
  private final Clock clock;

  public FamilyAdminService(
      MembershipRepository repository, FamilyAccountService families, AdministrationAccess access,
      ErasedAccounts erased, MembershipNotices notices,
      @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.families = families; this.access = access; this.erased = erased;
    this.notices = notices; this.tx = tx; this.clock = clock;
  }

  public FamilyOverview list(UUID actor, UUID sid, UUID memberId) {
    return tx.execute(s -> {
      access.require(actor, sid, MembershipAdminService.PERMISSION);
      return families.overview(repository.member(memberId).orElseThrow(FamilyAdminService::noMember));
    });
  }

  /** Removing an account that is already removed changes nothing: no second event, no second notification. */
  public void remove(UUID actor, UUID sid, UUID memberId, UUID account, String reason) {
    tx.executeWithoutResult(s -> {
      access.require(actor, sid, MembershipAdminService.PERMISSION);
      // A deletion of the holder waits for this, or this for it.
      repository.holdMember(memberId);
      // The holder's account row before the membership row, as the holder's own commands take them: the
      // notification below needs the account row, and taking it later could deadlock with the holder.
      if (erased.erased(memberId)) throw noMember();
      repository.memberForUpdate(memberId).orElseThrow(FamilyAdminService::noMember);
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      if (!families.closeFor(memberId, account, now)) return;
      repository.event(memberId, actor, FamilyAccountService.REMOVED, text(reason), now);
      notices.familyAccountRemovedByStaff(memberId, now);
    });
  }

  private static String text(String reason) {
    if (reason == null) return null;
    String stripped = reason.strip();
    return stripped.isEmpty() ? null : stripped;
  }

  private static DomainException noMember() {
    return new DomainException(Kind.NOT_FOUND, "MEMBER_NOT_FOUND");
  }
}
