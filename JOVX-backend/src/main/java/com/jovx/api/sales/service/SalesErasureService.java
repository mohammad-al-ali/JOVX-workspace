package com.jovx.api.sales.service;

import com.jovx.api.sales.api.SalesErasure;
import com.jovx.api.sales.repository.SalesRepository;
import java.time.Instant;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
@Profile("local-postgres")
public class SalesErasureService implements SalesErasure {
  private final SalesRepository repository;

  public SalesErasureService(SalesRepository repository) {
    this.repository = repository;
  }

  public void eraseMember(UUID memberAccount, Instant now) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Sales erasure must join the caller's transaction");
    repository.expirePendingCancellations(memberAccount, now);
    repository.eraseCancellationReasons(memberAccount);
  }
}
