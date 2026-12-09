package com.jovx.api.catalog.service;

import com.jovx.api.catalog.api.ProductFavouriteErasure;
import com.jovx.api.catalog.repository.CatalogRepository;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/** Favourites are deleted with the account: the platform keeps nothing of what it marked. */
@Service
@Profile("local-postgres")
public class ProductFavouriteErasureService implements ProductFavouriteErasure {
  private final CatalogRepository repository;

  public ProductFavouriteErasureService(CatalogRepository repository) {
    this.repository = repository;
  }

  @Override
  public void eraseAccount(UUID account) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Favourite erasure must join the caller's transaction");
    repository.eraseFavourites(account);
  }
}
