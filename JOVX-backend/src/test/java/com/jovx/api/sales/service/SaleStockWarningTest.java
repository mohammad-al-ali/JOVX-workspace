package com.jovx.api.sales.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.api.ProductSales;
import com.jovx.api.catalog.api.ProductSales.SellableProduct;
import com.jovx.api.membership.api.MemberScans;
import com.jovx.api.membership.api.MemberScans.ScannedMember;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerLookup.StoreRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.points.api.PointsCredits;
import com.jovx.api.sales.dto.SalesDtos.LineRequest;
import com.jovx.api.sales.dto.SalesDtos.SaleRequest;
import com.jovx.api.sales.dto.SalesDtos.SaleView;
import com.jovx.api.sales.model.SalesModels.*;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.wallets.api.WalletDebits;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Owner decision 2026-12-21: a product sale may ask for more than the tracked stock holds. It goes through, every line
 * beyond the stock is named in stockWarnings (in the order of the request), and the stock is lowered by the full
 * quantity (the catalog stops it at zero).
 */
class SaleStockWarningTest {
  private static final Instant NOW = Instant.parse("2026-12-21T09:00:00Z");
  private final SalesRepository repository = mock(SalesRepository.class);
  private final Sellers sellers = mock(Sellers.class);
  private final MemberScans scans = mock(MemberScans.class);
  private final ProductSales products = mock(ProductSales.class);
  private final WalletDebits wallets = mock(WalletDebits.class);
  private final SaleViews views = mock(SaleViews.class);
  private final SaleService sales = new SaleService(repository, sellers, scans, products, wallets,
      mock(PointsCredits.class), views, mock(SaleEvents.class), mock(CartService.class),
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));

  private final UUID holder = UUID.randomUUID(), seller = UUID.randomUUID(), session = UUID.randomUUID();
  private final UUID partnerId = UUID.randomUUID(), storeId = UUID.randomUUID(), cardId = UUID.randomUUID();
  private final Scan scan = new Scan(UUID.randomUUID(), partnerId, storeId, holder, cardId, ScanMethod.QR, seller, NOW,
      NOW.plusSeconds(300), null, null);

  SaleStockWarningTest() {
    var partner = new PartnerRef(partnerId, "ACTIVE", "متجر", BigDecimal.TEN, PartnerTier.REGULAR, null);
    var store = new StoreRef(storeId, partnerId, "متجر", "ACTIVE");
    when(sellers.of(seller, session, "PARTNER"))
        .thenReturn(new Sellers.Seller(seller, partner, true, Map.of(storeId, store), Set.of()));
    when(repository.lockScan(scan.id())).thenReturn(Optional.of(scan));
    when(scans.holdForSale(cardId)).thenReturn(Optional.of(new ScannedMember(holder, cardId, "JVX-1", "•••• 1", true, true, null)));
    when(wallets.debitSalePoints(any(), anyLong(), any(), any(), any())).thenReturn(true);
    SaleViewFixture.receiptsOf(views);
  }

  private SellableProduct product(String name, Integer stock) {
    var id = UUID.randomUUID();
    var p = new SellableProduct(id, storeId, partnerId, name, 10_000, 9_000, "SYP", 200, stock, true, null);
    when(products.lockForSale(eq(id), any())).thenReturn(Optional.of(p));
    return p;
  }

  private SaleView sell(LineRequest... lines) {
    return sales.sell(seller, session, "PARTNER",
        new SaleRequest(UUID.randomUUID(), scan.id(), SaleKind.PRODUCTS, List.of(lines), null, null, null));
  }

  @Test
  void aLineBeyondTheStockIsAllowedAndNamedInTheWarnings() {
    var short1 = product("كنافة", 3);
    var zero = product("عصير", 0);
    var covered = product("خبز", 10);
    var untracked = product("هدية", null);

    var view = sell(new LineRequest(short1.id(), 4), new LineRequest(covered.id(), 10), new LineRequest(zero.id(), 2),
        new LineRequest(untracked.id(), 1000));

    assertEquals(2, view.stockWarnings().size());
    var first = view.stockWarnings().get(0);
    assertEquals(short1.id(), first.productId());
    assertEquals("كنافة", first.name());
    assertEquals(4, first.requested());
    assertEquals(3, first.available());
    var second = view.stockWarnings().get(1);
    assertEquals(zero.id(), second.productId());
    assertEquals(2, second.requested());
    assertEquals(0, second.available());
    verify(products).takeStock(short1.id(), 4, NOW);
    verify(products).takeStock(zero.id(), 2, NOW);
    verify(products).takeStock(covered.id(), 10, NOW);
    verify(repository).insertSale(any(), any());
  }

  @Test
  void aSaleTheStockCoversHasNoWarnings() {
    var a = product("كنافة", 5);
    var view = sell(new LineRequest(a.id(), 5));
    assertTrue(view.stockWarnings().isEmpty());
    verify(products).takeStock(a.id(), 5, NOW);
  }

  @Test
  void aProductThatIsNotSellableIsStillRefused() {
    var id = UUID.randomUUID();
    when(products.lockForSale(eq(id), any())).thenReturn(Optional.of(
        new SellableProduct(id, storeId, partnerId, "x", 10_000, 9_000, "SYP", 200, 0, false, null)));
    var refused = assertThrows(com.jovx.api.common.DomainException.class, () -> sell(new LineRequest(id, 1)));
    assertEquals("PRODUCT_NOT_AVAILABLE", refused.code());
    verify(products, never()).takeStock(any(), anyInt(), any());
  }
}
