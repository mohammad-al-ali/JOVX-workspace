package com.jovx.api.catalog.service;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.model.CatalogModels.Product;
import com.jovx.api.catalog.model.CatalogModels.ReviewStatus;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;

/** A sale changes the Home "Biggest discounts" list only when a product sells out or comes back. */
class ProductSaleStockCacheTest {
  static final Instant NOW = Instant.parse("2026-11-30T09:00:00Z");
  final CatalogRepository repository = mock(CatalogRepository.class);
  final TopDiscountCache topDiscounts = mock(TopDiscountCache.class);
  final ProductSaleService sales =
      new ProductSaleService(repository, mock(PartnerLookup.class), mock(ImageStore.class), topDiscounts);
  final UUID id = UUID.randomUUID();

  void stock(boolean tracked, Integer stock) {
    when(repository.lock(id)).thenReturn(Optional.of(new Product(id, UUID.randomUUID(), UUID.randomUUID(),
        UUID.randomUUID(), UUID.randomUUID(), "كنافة", null, 1000, "SYP", null, 20, tracked, stock,
        ReviewStatus.APPROVED, null, true, 1, NOW, NOW)));
  }

  @Test
  void sellingTheLastPiecesDropsTheListButAnOrdinarySaleDoesNot() {
    stock(true, 5);
    sales.takeStock(id, 2, NOW);
    verify(repository).updateStock(id, 3, NOW);
    verifyNoInteractions(topDiscounts);

    sales.takeStock(id, 5, NOW);
    verify(repository).updateStock(id, 0, NOW);
    verify(topDiscounts, times(1)).changed();
  }

  @Test
  void aSaleBeyondTheStockStopsTheStockAtZeroNeverBelow() {
    stock(true, 2);
    sales.takeStock(id, 5, NOW);
    verify(repository).updateStock(id, 0, NOW);
    verify(topDiscounts, times(1)).changed();

    stock(true, 0);
    sales.takeStock(id, 3, NOW);
    verify(repository, times(2)).updateStock(id, 0, NOW);
    verify(topDiscounts, times(1)).changed(); // it was already sold out: nothing new for the Home list
  }

  @Test
  void aReturnDropsTheListOnlyWhenTheProductWasSoldOut() {
    stock(true, 4);
    sales.returnStock(id, 1, NOW);
    verify(repository).updateStock(id, 5, NOW);
    verifyNoInteractions(topDiscounts);

    stock(true, 0);
    sales.returnStock(id, 1, NOW);
    verify(repository).updateStock(id, 1, NOW);
    verify(topDiscounts, times(1)).changed();
  }

  @Test
  void aProductWithoutStockTrackingNeverTouchesTheList() {
    stock(false, null);
    sales.takeStock(id, 3, NOW);
    sales.returnStock(id, 3, NOW);
    verify(repository, never()).updateStock(any(), anyInt(), eq(NOW));
    verifyNoInteractions(topDiscounts);
  }
}
