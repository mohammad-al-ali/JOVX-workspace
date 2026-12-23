package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.dto.CatalogDtos.CreateProductRequest;
import com.jovx.api.catalog.dto.CatalogDtos.ProductRequest;
import com.jovx.api.catalog.dto.CatalogDtos.UpdateProductRequest;
import com.jovx.api.catalog.model.CatalogModels.Category;
import com.jovx.api.catalog.model.CatalogModels.Product;
import com.jovx.api.catalog.model.CatalogModels.ProductDraft;
import com.jovx.api.catalog.model.CatalogModels.ReviewStatus;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerLookup.StoreRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Owner decision 2026-12-20: the partner types only the price. A product request without points stores the minimum
 * for its price; typed points are kept when they reach the minimum and refused below it.
 */
class CatalogProductPointsTest {
  private static final UUID ACTOR = UUID.randomUUID(), SESSION = UUID.randomUUID(), STORE = UUID.randomUUID(),
      PARTNER = UUID.randomUUID(), CATEGORY = UUID.randomUUID(), PRODUCT = UUID.randomUUID();

  private final CatalogRepository repository = mock(CatalogRepository.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final CatalogService service = new CatalogService(repository, partners, mock(ActorAccess.class),
      mock(ImageStore.class), mock(ImageProcessor.class),
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.systemUTC(), mock(TopDiscountCache.class));

  @BeforeEach
  void aPartnerWithOneStoreAndAnActiveCategory() {
    when(partners.store(STORE)).thenReturn(Optional.of(new StoreRef(STORE, PARTNER, "متجر", "ACTIVE")));
    when(partners.ownedBy(ACTOR)).thenReturn(Optional.of(
        new PartnerRef(PARTNER, "ACTIVE", "متجر", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(repository.category(CATEGORY)).thenReturn(Optional.of(new Category(CATEGORY, "طعام", 1, true)));
  }

  private static ProductRequest request(long price, Long points) {
    return new ProductRequest(CATEGORY, "برغر", null, price, null, points, false, null);
  }

  private Product created(long price, Long points) {
    service.create(ACTOR, SESSION, "PARTNER", STORE, new CreateProductRequest(UUID.randomUUID(), request(price, points)));
    var stored = ArgumentCaptor.forClass(Product.class);
    verify(repository).insertProduct(stored.capture(), eq(ACTOR));
    return stored.getValue();
  }

  private Product stored(long price, long points) {
    return new Product(PRODUCT, UUID.randomUUID(), STORE, PARTNER, CATEGORY, "برغر", null, price, "SYP", null, points,
        false, null, ReviewStatus.APPROVED, null, true, 3, Instant.EPOCH, Instant.EPOCH);
  }

  private ProductDraft updated(Product before, long price, Long points) {
    when(repository.lock(PRODUCT)).thenReturn(Optional.of(before));
    when(repository.product(PRODUCT)).thenReturn(Optional.of(before));
    service.update(ACTOR, SESSION, "PARTNER", PRODUCT, new UpdateProductRequest(before.version(), request(price, points)));
    var draft = ArgumentCaptor.forClass(ProductDraft.class);
    verify(repository).updateDetails(eq(PRODUCT), draft.capture(), any(), any(), any());
    return draft.getValue();
  }

  @Test
  void createWithoutPointsStoresTheMinimumForThePrice() {
    assertEquals(200, created(10_000, null).points(), "2% of 10,000");
  }

  @Test
  void createWithoutPointsRoundsTheMinimumHalfUp() {
    assertEquals(247, created(12_345, null).points(), "2% of 12,345 is 246.9");
  }

  @Test
  void createKeepsExplicitPointsAboveTheMinimum() {
    assertEquals(500, created(10_000, 500L).points());
  }

  @Test
  void createKeepsExplicitPointsEqualToTheMinimum() {
    assertEquals(200, created(10_000, 200L).points());
  }

  @Test
  void createRefusesExplicitPointsBelowTheMinimum() {
    var refused = assertThrows(DomainException.class, () -> created(10_000, 199L));
    assertEquals("POINTS_BELOW_MINIMUM", refused.code());
    verify(repository, never()).insertProduct(any(), any());
  }

  @Test
  void updateWithoutPointsStoresTheMinimumForTheNewPrice() {
    assertEquals(400, updated(stored(10_000, 900), 20_000, null).points(),
        "2% of the new 20,000, not the 900 stored before");
  }

  @Test
  void updateKeepsExplicitPointsAboveTheMinimum() {
    assertEquals(900, updated(stored(10_000, 200), 20_000, 900L).points());
  }

  @Test
  void updateRefusesExplicitPointsBelowTheMinimumOfTheNewPrice() {
    var refused = assertThrows(DomainException.class, () -> updated(stored(10_000, 200), 20_000, 399L));
    assertEquals("POINTS_BELOW_MINIMUM", refused.code());
    verify(repository, never()).updateDetails(any(), any(), any(), any(), any());
  }

  @Test
  void updateWithoutPointsOfAnUnchangedProductAtTheMinimumNeedsNoNewReview() {
    updated(stored(10_000, 200), 10_000, null);
    verify(repository).updateDetails(eq(PRODUCT), any(), eq(ReviewStatus.APPROVED), any(), any());
  }
}
