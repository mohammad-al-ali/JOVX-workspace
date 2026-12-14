package com.jovx.api.partners.service;

import com.jovx.api.partners.api.PartnerFavouriteErasure;
import com.jovx.api.partners.repository.PartnerFavouriteRepository;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/** Favourites are deleted with the account: the platform keeps nothing of what it marked. */
@Service
@Profile("local-postgres")
public class PartnerFavouriteErasureService implements PartnerFavouriteErasure {
  private final PartnerFavouriteRepository repository;

  public PartnerFavouriteErasureService(PartnerFavouriteRepository repository) {
    this.repository = repository;
  }

  @Override
  public void eraseAccount(UUID account) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Favourite erasure must join the caller's transaction");
    repository.eraseAccount(account);
  }
}
