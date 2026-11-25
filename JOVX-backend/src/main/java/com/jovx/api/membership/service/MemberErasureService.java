package com.jovx.api.membership.service;

import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.membership.api.MembershipErasure;
import com.jovx.api.membership.model.MembershipModels.Member;
import com.jovx.api.membership.repository.MembershipRepository;
import java.time.Instant;
import java.util.*;
import java.util.stream.Collectors;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
@Profile("local-postgres")
public class MemberErasureService implements MembershipErasure {
  static final String DELETED = "ACCOUNT_DELETED";
  private static final Logger LOG = LoggerFactory.getLogger(MemberErasureService.class);
  private final MembershipRepository repository;
  private final ImageStore images;

  public MemberErasureService(MembershipRepository repository, ImageStore images) {
    this.repository = repository; this.images = images;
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
    repository.event(member, actor, DELETED, now);
    // Last: a deleted membership row accepts no further change.
    repository.eraseMember(member, now);
    return picture;
  }

  public void discardPicture(String key) {
    try {
      images.delete(key);
    } catch (RuntimeException e) {
      LOG.warn("Could not delete the picture of a deleted account; remove object {} by hand", key, e);
    }
  }

  public Map<UUID, String> memberNumbers(Collection<UUID> accounts) {
    return repository.members(accounts).stream().collect(Collectors.toMap(Member::accountId, Member::memberNumber));
  }

  private static void requireTransaction() {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Membership erasure must join the caller's transaction");
  }
}
