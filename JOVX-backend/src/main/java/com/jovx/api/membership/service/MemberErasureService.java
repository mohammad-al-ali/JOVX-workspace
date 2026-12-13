package com.jovx.api.membership.service;

import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.membership.api.MembershipErasure;
import com.jovx.api.membership.model.MembershipModels.Member;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.membership.repository.RenewalRequestRepository;
import java.time.Instant;
import java.util.*;
import java.util.stream.Collectors;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
@Profile("local-postgres")
public class MemberErasureService implements MembershipErasure {
  static final String DELETED = "ACCOUNT_DELETED";
  private final MembershipRepository repository;
  private final ObjectDeletions deletions;

  private final FamilyAccountService families;
  private final RenewalRequestRepository renewalRequests;

  public MemberErasureService(
      MembershipRepository repository, ObjectDeletions deletions, FamilyAccountService families,
      RenewalRequestRepository renewalRequests) {
    this.repository = repository; this.deletions = deletions; this.families = families;
    this.renewalRequests = renewalRequests;
  }

  public void lockForErasure(UUID member) {
    requireTransaction();
    repository.lockMemberForErasure(member);
  }

  public Optional<String> erase(UUID member, UUID actor, Instant now) {
    requireTransaction();
    repository.memberForUpdate(member).orElseThrow(() -> new IllegalStateException("No membership to erase"));
    var picture = Optional.ofNullable(repository.avatarKey(member));
    repository.retireCard(member, now);
    repository.dropAllScanTokens(member);
    repository.dropOfflineDevices(member);
    // The family accounts go with their holder (owner decision 2026-11-29).
    families.closeAll(member, now);
    repository.eraseEventReasons(member);
    renewalRequests.closeFor(member, now);
    repository.event(member, actor, DELETED, now);
    // Last: a deleted membership row accepts no further change.
    repository.eraseMember(member, now);
    // Recorded with the erasure, so the picture is removed even if the process stops after the commit.
    picture.ifPresent(key -> deletions.schedule(key, now));
    return picture;
  }

  public void discardPicture(String key) {
    deletions.deleteNow(key);
  }

  public Map<UUID, String> memberNumbers(Collection<UUID> accounts) {
    return repository.members(accounts).stream().collect(Collectors.toMap(Member::accountId, Member::memberNumber));
  }

  private static void requireTransaction() {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Membership erasure must join the caller's transaction");
  }
}
