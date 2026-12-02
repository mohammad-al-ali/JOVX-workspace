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

  /** The partner the sale already read: its minimum discount comes from the lookup, its tier from the caller. */
  void partner() {
    when(partners.byId(partnerId)).thenReturn(Optional.of(
        new PartnerRef(partnerId, "ACTIVE", "متجر", new BigDecimal("10"), PartnerTier.REGULAR, null)));
  }

  @Test
  void lockedForSaleAGoldPartnerEarnsEightPercentWhenItSetLess() {
    partner();
    var p = product(10_000, 200);
    when(repository.lock(p.id())).thenReturn(Optional.of(p));
    assertEquals(800, sales.lockForSale(p.id(), PartnerTier.GOLD).orElseThrow().points());
  }

  @Test
  void aHigherPartnerSettingIsKeptAndTheStoredProductIsNotTouched() {
    partner();
    var p = product(10_000, 900);
    when(repository.lock(p.id())).thenReturn(Optional.of(p));
    assertEquals(900, sales.lockForSale(p.id(), PartnerTier.SILVER).orElseThrow().points());
    verify(repository, never()).updateStock(any(), anyInt(), any());
    assertEquals(900, p.points());
  }

  @Test
  void aRegularPartnerKeepsWhatItSet() {
    partner();
    var p = product(10_000, 200);
    when(repository.lock(p.id())).thenReturn(Optional.of(p));
    assertEquals(200, sales.lockForSale(p.id(), PartnerTier.REGULAR).orElseThrow().points());
  }

  @Test
  void theInvoicePickerListsTheSameEffectivePoints() {
    partner();
    var p = product(12_345, 247);
    when(repository.storeProducts(storeId)).thenReturn(List.of(p));
    when(repository.images(anyCollection())).thenReturn(java.util.Map.of());
    assertEquals(494, sales.sellableIn(storeId, PartnerTier.BRONZE).getFirst().points());
  }

  @Test
  void theTierIsTheCallersAndThePartnerIsNotAskedForIt() {
    when(partners.byId(partnerId)).thenReturn(Optional.empty());
    var p = product(10_000, 100);
    when(repository.lock(p.id())).thenReturn(Optional.of(p));
    assertEquals(800, sales.lockForSale(p.id(), PartnerTier.GOLD).orElseThrow().points(),
        "the sale read the tier once; the lookup cannot change it half way");
    assertEquals(200, sales.lockForSale(p.id(), PartnerTier.REGULAR).orElseThrow().points());
  }
}
