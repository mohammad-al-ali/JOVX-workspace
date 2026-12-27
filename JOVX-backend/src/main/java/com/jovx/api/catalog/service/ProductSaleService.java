package com.jovx.api.catalog.service;

import com.jovx.api.catalog.api.ProductSales;
import com.jovx.api.catalog.model.CatalogModels.*;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerTier;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/** The catalog seen by the point of sale; prices follow the same rules as the member's store page. */
@Service
@Profile("local-postgres")
public class ProductSaleService implements ProductSales {
  private final CatalogRepository repository;
  private final PartnerLookup partners;
  private final ImageStore images;
  private final TopDiscountCache topDiscounts;

  public ProductSaleService(CatalogRepository repository, PartnerLookup partners, ImageStore images,
      TopDiscountCache topDiscounts) {
    this.repository = repository; this.partners = partners; this.images = images; this.topDiscounts = topDiscounts;
  }

  public List<SellableProduct> sellableIn(UUID storeId, PartnerTier tier) {
    var products = repository.storeProducts(storeId);
    if (products.isEmpty()) return List.of();
    var discount = minimumDiscount(products.getFirst().partnerId());
    var stored = repository.images(products.stream().map(Product::id).toList());
    return products.stream().map(p -> sellable(p, discount, tier, stored.getOrDefault(p.id(), List.of())))
        .filter(SellableProduct::sellable).toList();
  }

  public Optional<SellableProduct> view(UUID productId) {
    return repository.product(productId).map(p -> {
      var partner = partners.byId(p.partnerId());
      return sellable(p,
          partner.map(PartnerLookup.PartnerRef::minimumDiscountPercent).orElse(BigDecimal.ZERO),
          partner.map(PartnerLookup.PartnerRef::tier).orElse(PartnerTier.REGULAR),
          repository.images(List.of(p.id())).getOrDefault(p.id(), List.of()));
    });
  }

  public Optional<SellableProduct> lockForSale(UUID productId, PartnerTier tier) {
    return repository.lock(productId).map(p -> sellable(p, minimumDiscount(p.partnerId()), tier, List.of()));
  }

  public void takeStock(UUID productId, int quantity, Instant now) {
    var p = repository.lock(productId).orElseThrow();
    if (!p.stockTracked()) return;
    // A sale beyond the stock is allowed (owner decision 2026-12-21): the stock stops at zero, never below.
    repository.updateStock(productId, Math.max(0, p.stock() - quantity), now);
    // Only selling out changes what members are shown; other sales leave the Home list as it is.
    if (p.stock() > 0 && p.stock() <= quantity) topDiscounts.changed();
  }

  public void returnStock(UUID productId, int quantity, Instant now) {
    repository.lock(productId).filter(Product::stockTracked)
        .ifPresent(p -> {
          repository.updateStock(productId, Math.min(com.jovx.api.catalog.model.CatalogModels.MAX_STOCK, p.stock() + quantity), now);
          if (p.stock() == 0 && quantity > 0) topDiscounts.changed(); // back in stock
        });
  }

  private BigDecimal minimumDiscount(UUID partnerId) {
    return partners.byId(partnerId).map(PartnerLookup.PartnerRef::minimumDiscountPercent).orElse(BigDecimal.ZERO);
  }

  /** The points are what the member earns now (the partner's or the tier minimum); the stored points never change. */
  private SellableProduct sellable(Product p, BigDecimal discount, PartnerTier tier, List<ProductImage> stored) {
    return new SellableProduct(p.id(), p.storeId(), p.partnerId(), p.name(), p.priceAmount(),
        Rules.effectiveMemberPrice(p, discount), p.currency(),
        tier.earnedPoints(p.points(), p.priceAmount()), p.stockTracked() ? p.stock() : null,
        p.reviewStatus() == ReviewStatus.APPROVED && p.published(),
        stored.isEmpty() ? null : images.publicUrl(stored.getFirst().objectKey()));
  }
}
