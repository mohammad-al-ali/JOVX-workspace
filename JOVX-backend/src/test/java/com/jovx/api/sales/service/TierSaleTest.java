package com.jovx.api.sales.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.api.ProductSales;
import com.jovx.api.catalog.api.ProductSales.SellableProduct;
import com.jovx.api.common.DomainException;
import com.jovx.api.membership.api.MemberScans;
import com.jovx.api.membership.api.MemberScans.ScannedMember;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerLookup.StoreRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.points.api.PointsCredits;
import com.jovx.api.sales.dto.SalesDtos.LineRequest;
import com.jovx.api.sales.dto.SalesDtos.SaleRequest;
import com.jovx.api.sales.model.SalesModels.*;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.wallets.api.WalletDebits;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** A sale pays the partner's tier: the points of a free sale default to the tier minimum, and the tier is kept. */
class TierSaleTest {
  private static final Instant NOW = Instant.parse("2026-12-01T09:00:00Z");
  private final SalesRepository repository = mock(SalesRepository.class);
  private final Sellers sellers = mock(Sellers.class);
  private final MemberScans scans = mock(MemberScans.class);
  private final ProductSales products = mock(ProductSales.class);
  private final WalletDebits wallets = mock(WalletDebits.class);
  private final PointsCredits credits = mock(PointsCredits.class);
  private final SaleViews views = mock(SaleViews.class);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final SaleService sales = new SaleService(repository, sellers, scans, products, wallets, credits, views,
      mock(SaleEvents.class), mock(CartService.class), tx, Clock.fixed(NOW, ZoneOffset.UTC));

  private final UUID holder = UUID.randomUUID(), seller = UUID.randomUUID(), session = UUID.randomUUID();
  private final UUID partnerId = UUID.randomUUID(), storeId = UUID.randomUUID(), cardId = UUID.randomUUID();
  private final Scan scan = new Scan(UUID.randomUUID(), partnerId, storeId, holder, cardId, ScanMethod.QR, seller, NOW,
      NOW.plusSeconds(300), null, null);

  private void sellerOfTier(PartnerTier tier) {
    SaleViewFixture.receiptsOf(views);
    var partner = new PartnerRef(partnerId, "ACTIVE", "متجر", BigDecimal.TEN, tier,
        tier.featured() ? LocalDate.of(2027, 1, 31) : null);
    var store = new StoreRef(storeId, partnerId, "متجر", "ACTIVE");
    when(sellers.of(seller, session, "PARTNER"))
        .thenReturn(new Sellers.Seller(seller, partner, true, Map.of(storeId, store), Set.of()));
    when(repository.lockScan(scan.id())).thenReturn(Optional.of(scan));
    when(scans.holdForSale(cardId)).thenReturn(Optional.of(new ScannedMember(holder, cardId, "JVX-1", "•••• 1", true, true, null)));
    when(wallets.debitSalePoints(any(), anyLong(), any(), any(), any())).thenReturn(true);
  }

  private Sale free(Long points) {
    sales.sell(seller, session, "PARTNER", new SaleRequest(UUID.randomUUID(), scan.id(), SaleKind.FREE, null, 100_000L, null, points));
    var stored = ArgumentCaptor.forClass(Sale.class);
    verify(repository).insertSale(stored.capture(), any());
    return stored.getValue();
  }

  @Test
  void aFreeSaleOfAGoldPartnerDefaultsToEightPercentAndTheWalletPaysTheSame() {
    sellerOfTier(PartnerTier.GOLD);
    var sale = free(null);
    assertEquals(8_000, sale.points());
    assertEquals("GOLD", sale.partnerTier());
    verify(wallets).debitSalePoints(eq(partnerId), eq(8_000L), eq(sale.id()), eq(seller), eq(NOW));
    verify(credits).credit(eq(holder), eq(8_000L), eq("SALE"), eq(sale.id()), eq(NOW));
  }

  @Test
  void eachTierHasItsOwnDefault() {
    for (var tier : List.of(PartnerTier.SILVER, PartnerTier.BRONZE)) {
      var fresh = new TierSaleTest();
      fresh.sellerOfTier(tier);
      var sale = fresh.free(null);
      assertEquals(tier.pointsPercent() * 1_000L, sale.points());
      assertEquals(tier.name(), sale.partnerTier());
    }
  }

  @Test
  void aTypedValueBelowTheTierMinimumIsRefused() {
    sellerOfTier(PartnerTier.GOLD);
    var refused = assertThrows(DomainException.class, () -> sales.sell(seller, session, "PARTNER",
        new SaleRequest(UUID.randomUUID(), scan.id(), SaleKind.FREE, null, 100_000L, null, 7_999L)));
    assertEquals("POINTS_BELOW_MINIMUM", refused.code());
    verify(repository, never()).insertSale(any(), any());
    verifyNoInteractions(credits);
    verify(wallets, never()).debitSalePoints(any(), anyLong(), any(), any(), any());
  }

  @Test
  void aTypedValueAtOrAboveTheMinimumIsKept() {
    sellerOfTier(PartnerTier.GOLD);
    assertEquals(9_000, free(9_000L).points());
  }

  @Test
  void theRegularMinimumStillWorksAndStoresNoTier() {
    sellerOfTier(PartnerTier.REGULAR);
    var sale = free(null);
    assertEquals(2_000, sale.points());
    assertNull(sale.partnerTier());
  }

  @Test
  void aRegularPartnerMayStillTypeTheBaseMinimum() {
    sellerOfTier(PartnerTier.REGULAR);
    assertEquals(2_000, free(2_000L).points());
  }

  @Test
  void aProductSaleCreditsTheEffectivePointsTheCatalogReportsAndKeepsTheTier() {
    sellerOfTier(PartnerTier.SILVER);
    var product = new SellableProduct(UUID.randomUUID(), storeId, partnerId, "شاورما", 10_000, 9_000, "SYP", 600, null, true, null);
    when(products.lockForSale(product.id(), PartnerTier.SILVER)).thenReturn(Optional.of(product));
    sales.sell(seller, session, "PARTNER", new SaleRequest(UUID.randomUUID(), scan.id(), SaleKind.PRODUCTS,
        List.of(new LineRequest(product.id(), 2)), null, null, null));
    var stored = ArgumentCaptor.forClass(Sale.class);
    var lines = ArgumentCaptor.forClass(List.class);
    verify(repository).insertSale(stored.capture(), lines.capture());
    assertEquals(1_200, stored.getValue().points());
    assertEquals("SILVER", stored.getValue().partnerTier());
    assertEquals(600, ((SaleLine) lines.getValue().getFirst()).unitPoints());
    verify(wallets).debitSalePoints(eq(partnerId), eq(1_200L), any(), eq(seller), eq(NOW));
  }
}
