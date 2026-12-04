package com.jovx.api.catalog.service;

import com.jovx.api.catalog.api.ProductDirectory;
import com.jovx.api.catalog.model.CatalogModels.Rules;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.partners.api.PartnerLookup;
import java.util.Optional;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/** catalog::api {@link ProductDirectory}: one product with the member visibility rule of the store page. */
@Service
@Profile("local-postgres")
public class ProductDirectoryService implements ProductDirectory {
  private final CatalogRepository repository;
  private final PartnerLookup partners;

  public ProductDirectoryService(CatalogRepository repository, PartnerLookup partners) {
    this.repository = repository;
    this.partners = partners;
  }

  @Override
  public Optional<ProductRef> product(UUID productId) {
    return repository.product(productId).map(p -> {
      boolean storeActive = partners.store(p.storeId()).map(PartnerLookup.StoreRef::active).orElse(false);
      boolean partnerActive = partners.byId(p.partnerId()).map(PartnerLookup.PartnerRef::active).orElse(false);
      return new ProductRef(p.id(), p.storeId(), Rules.visibleToMembers(p, storeActive, partnerActive));
    });
  }
}
