package com.jovx.api.membership.service;

import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.notifications.api.MemberAudience;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/** Members with a current membership, for administration messages to members. */
@Component
@Profile("local-postgres")
class MembershipAudience implements MemberAudience {
  private final MembershipRepository repository;

  MembershipAudience(MembershipRepository repository) {
    this.repository = repository;
  }

  @Override
  public List<UUID> activeMemberAccounts(Instant now) {
    return repository.currentMemberAccounts(now);
  }
}
