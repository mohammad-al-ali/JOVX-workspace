package com.jovx.api.rewards.service;

import com.jovx.api.rewards.api.RewardsErasure;
import com.jovx.api.rewards.repository.RewardsRepository;
import java.time.Instant;
import java.util.TreeSet;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
@Profile("local-postgres")
public class RewardsErasureService implements RewardsErasure {
  private final RewardsRepository repository;

  public RewardsErasureService(RewardsRepository repository) {
    this.repository = repository;
  }

  /**
   * What stays: reservations (product name, points paid, pickup text, dates, the staff who delivered), the audit log
   * and delivered scans carry no name or phone. What goes: the free-text cancellation reasons (administration may
   * have named the member) and scans no delivery refers to. READY reservations are closed and their pieces returned.
   * No notice is raised: the account no longer receives any.
   */
  @Override
  public void eraseMember(UUID memberAccount, Instant now) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Rewards erasure must join the caller's transaction");
    // The caller holds the member's advisory lock and account row (the module's lock order, see RewardsRepository).
    // Every reservation first, then the products in id order: no two erasures or expiries can wait on each other.
    var ready = repository.lockReady(memberAccount);
    var products = new TreeSet<UUID>();
    ready.forEach(r -> products.add(r.productId()));
    products.forEach(repository::lockProduct);
    for (var r : ready) {
      repository.returnPiece(r.productId(), now);
      repository.markCancelled(r.id(), now, null, null);
    }
    repository.clearCancelReasons(memberAccount);
    repository.deleteUnusedScans(memberAccount);
  }
}
