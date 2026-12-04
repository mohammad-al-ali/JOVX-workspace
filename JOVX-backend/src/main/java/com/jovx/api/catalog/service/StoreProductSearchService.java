package com.jovx.api.catalog.service;

import com.jovx.api.catalog.model.CatalogModels.ArabicText;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.partners.api.StoreProductSearch;
import java.util.Set;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/** Lets the public stores list find stores by product name, with the catalog's own visibility and Arabic rules. */
@Service
@Profile("local-postgres")
public class StoreProductSearchService implements StoreProductSearch {
  private final CatalogRepository repository;

  public StoreProductSearchService(CatalogRepository repository) {
    this.repository = repository;
  }

  @Override
  public Set<UUID> storesSelling(String text) {
    String normalized = ArabicText.normalize(text);
    return normalized.isEmpty() ? Set.of() : repository.storesSellingName(normalized);
  }
}
