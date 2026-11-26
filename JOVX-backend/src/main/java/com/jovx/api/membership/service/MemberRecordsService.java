package com.jovx.api.membership.service;

import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.membership.model.MembershipModels.Member;
import com.jovx.api.membership.repository.MembershipRepository;
import java.time.Instant;
import java.util.*;
import java.util.stream.Collectors;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
@Profile("local-postgres")
public class MemberRecordsService implements MemberRecords {
  private final MembershipRepository repository;

  public MemberRecordsService(MembershipRepository repository) {
    this.repository = repository;
  }

  public boolean hold(UUID member) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Holding a member requires the caller's transaction");
    repository.holdMember(member);
    // Read after the lock: a deletion that held the member first has committed by now.
    return repository.member(member).isPresent();
  }

  public Set<UUID> currentCardHolders(Instant now) {
    return new HashSet<>(repository.currentCardHolders(now));
  }

  public Map<UUID, String> memberNumbers(Collection<UUID> accounts) {
    return repository.members(accounts).stream().collect(Collectors.toMap(Member::accountId, Member::memberNumber));
  }
}
