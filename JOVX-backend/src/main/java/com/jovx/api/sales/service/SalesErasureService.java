package com.jovx.api.sales.service;

import com.jovx.api.sales.api.SalesErasure;
import com.jovx.api.sales.repository.CartRepository;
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
  private final CartRepository carts;

  public SalesErasureService(SalesRepository repository, CartRepository carts) {
    this.repository = repository;
    this.carts = carts;
  }

  public void eraseMember(UUID memberAccount, Instant now) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Sales erasure must join the caller's transaction");
    repository.closeCancellations(memberAccount, now);
    carts.erase(memberAccount);
  }
}
