package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.model.CatalogModels.Product;
import com.jovx.api.catalog.model.CatalogModels.ReviewStatus;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;

/** The point of sale sees what the member earns: the partner's points or the tier minimum, whichever is more. */
class ProductSaleTierPointsTest {
  static final Instant NOW = Instant.parse("2026-12-01T09:00:00Z");
  final CatalogRepository repository = mock(CatalogRepository.class);
  final PartnerLookup partners = mock(PartnerLookup.class);
  final ProductSaleService sales =
      new ProductSaleService(repository, partners, mock(ImageStore.class), mock(TopDiscountCache.class));
  final UUID partnerId = UUID.randomUUID(), storeId = UUID.randomUUID();

  Product product(long price, long points) {
    return new Product(UUID.randomUUID(), UUID.randomUUID(), storeId, partnerId, UUID.randomUUID(), "شاورما", null,
        price, "SYP", null, points, false, null, ReviewStatus.APPROVED, null, true, 1, NOW, NOW);
  }

  void partner(PartnerTier tier) {
    when(partners.byId(partnerId)).thenReturn(Optional.of(
        new PartnerRef(partnerId, "ACTIVE", "متجر", new BigDecimal("10"), tier, tier.featured() ? java.time.LocalDate.of(2027, 1, 1) : null)));
  }

  @Test
  void lockedForSaleAGoldPartnerEarnsEightPercentWhenItSetLess() {
    partner(PartnerTier.GOLD);
    var p = product(10_000, 200);
    when(repository.lock(p.id())).thenReturn(Optional.of(p));
    assertEquals(800, sales.lockForSale(p.id()).orElseThrow().points());
  }

  @Test
  void aHigherPartnerSettingIsKeptAndTheStoredProductIsNotTouched() {
    partner(PartnerTier.SILVER);
    var p = product(10_000, 900);
    when(repository.lock(p.id())).thenReturn(Optional.of(p));
    assertEquals(900, sales.lockForSale(p.id()).orElseThrow().points());
    verify(repository, never()).updateStock(any(), anyInt(), any());
    assertEquals(900, p.points());
  }

  @Test
  void aRegularPartnerKeepsWhatItSet() {
    partner(PartnerTier.REGULAR);
    var p = product(10_000, 200);
    when(repository.lock(p.id())).thenReturn(Optional.of(p));
    assertEquals(200, sales.lockForSale(p.id()).orElseThrow().points());
  }

  @Test
  void theInvoicePickerListsTheSameEffectivePoints() {
    partner(PartnerTier.BRONZE);
    var p = product(12_345, 247);
    when(repository.storeProducts(storeId)).thenReturn(List.of(p));
    when(repository.images(anyCollection())).thenReturn(java.util.Map.of());
    assertEquals(494, sales.sellableIn(storeId).getFirst().points());
  }

  @Test
  void aPartnerThatCannotBeFoundSellsAtTheBaseRate() {
    when(partners.byId(partnerId)).thenReturn(Optional.empty());
    var p = product(10_000, 100);
    when(repository.lock(p.id())).thenReturn(Optional.of(p));
    assertEquals(200, sales.lockForSale(p.id()).orElseThrow().points());
  }
}
