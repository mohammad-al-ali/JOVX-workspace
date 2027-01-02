package com.jovx.api.sales.service;

import static com.jovx.api.sales.model.SalesModels.SCAN_WINDOW;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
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
import com.jovx.api.sales.dto.SalesDtos.FreeLineRequest;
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

/**
 * Owner decisions 2026-12-26: one invoice may carry store products and free lines; each free line keeps the free
 * sale's limits; the sale empties the buyer's cart of that store.
 */
class MixedInvoiceTest {
  private static final Instant NOW = Instant.parse("2026-12-26T09:00:00Z");
  private final SalesRepository repository = mock(SalesRepository.class);
  private final Sellers sellers = mock(Sellers.class);
  private final MemberScans scans = mock(MemberScans.class);
  private final ProductSales products = mock(ProductSales.class);
  private final WalletDebits wallets = mock(WalletDebits.class);
  private final SaleViews views = mock(SaleViews.class);
  private final CartService carts = mock(CartService.class);
  private final SaleService sales = new SaleService(repository, sellers, scans, products, wallets,
      mock(PointsCredits.class), views, mock(SaleEvents.class), carts,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));

  private final UUID holder = UUID.randomUUID(), seller = UUID.randomUUID(), session = UUID.randomUUID();
  private final UUID partnerId = UUID.randomUUID(), storeId = UUID.randomUUID(), cardId = UUID.randomUUID();
  private final Scan scan = new Scan(UUID.randomUUID(), partnerId, storeId, holder, cardId, ScanMethod.QR, seller, NOW,
      NOW.plusSeconds(300), null, null);

  MixedInvoiceTest() {
    var partner = new PartnerRef(partnerId, "ACTIVE", "متجر", BigDecimal.TEN, PartnerTier.REGULAR, null);
    var store = new StoreRef(storeId, partnerId, "متجر", "ACTIVE");
    when(sellers.of(seller, session, "PARTNER"))
        .thenReturn(new Sellers.Seller(seller, partner, true, Map.of(storeId, store), Set.of()));
    when(repository.lockScan(scan.id())).thenReturn(Optional.of(scan));
    when(scans.holdForSale(cardId))
        .thenReturn(Optional.of(new ScannedMember(holder, cardId, "JVX-1", "•••• 1", true, true, null)));
    when(wallets.debitSalePoints(any(), anyLong(), any(), any(), any())).thenReturn(true);
    SaleViewFixture.receiptsOf(views);
  }

  private UUID product() {
    var id = UUID.randomUUID();
    when(products.lockForSale(eq(id), any())).thenReturn(Optional.of(
        new SellableProduct(id, storeId, partnerId, "قميص", 10_000, 9_000, "SYP", 200, 5, true, null)));
    return id;
  }

  private SaleRequest invoice(List<LineRequest> lines, FreeLineRequest... free) {
    return new SaleRequest(UUID.randomUUID(), scan.id(), SaleKind.PRODUCTS, lines, null, null, null, List.of(free));
  }

  @Test
  @SuppressWarnings("unchecked")
  void productsAndAServiceMakeOneReceipt() {
    var id = product();

    sales.sell(seller, session, "PARTNER",
        invoice(List.of(new LineRequest(id, 2)), new FreeLineRequest("تركيب", 50_000L, null, null)));

    ArgumentCaptor<List<SaleLine>> lines = ArgumentCaptor.forClass(List.class);
    var sale = ArgumentCaptor.forClass(Sale.class);
    verify(repository).insertSale(sale.capture(), lines.capture());
    assertEquals(2, lines.getValue().size());
    var free = lines.getValue().get(1);
    assertNull(free.productId());
    assertEquals("تركيب", free.name());
    assertEquals(45_000, free.net(), "the partner's 10% minimum");
    assertEquals(1_000, free.points(), "2% of the price before discount");
    assertEquals(70_000, sale.getValue().grossAmount());
    assertEquals(63_000, sale.getValue().netAmount());
    assertEquals(1_400, sale.getValue().points());
    verify(products).takeStock(id, 2, NOW);
    verify(products, times(1)).takeStock(any(), anyInt(), any());
    verify(carts).clear(holder, storeId);
  }

  /** Owner request 2027-01-01: the seller may change a product's price and points on the invoice. */
  @Test
  @SuppressWarnings("unchecked")
  void aProductCanBeSoldForLessOrWithMorePoints() {
    var id = product();

    sales.sell(seller, session, "PARTNER", invoice(List.of(new LineRequest(id, 2, 8_000L, 500L))));

    ArgumentCaptor<List<SaleLine>> lines = ArgumentCaptor.forClass(List.class);
    var sale = ArgumentCaptor.forClass(Sale.class);
    verify(repository).insertSale(sale.capture(), lines.capture());
    assertEquals(10_000, lines.getValue().getFirst().unitPrice(), "the product's own price stays on the receipt");
    assertEquals(16_000, sale.getValue().netAmount());
    assertEquals(4_000, sale.getValue().discountAmount());
    assertEquals(1_000, sale.getValue().points());
    verify(wallets).debitSalePoints(eq(partnerId), eq(1_000L), any(), eq(seller), eq(NOW));
  }

  @Test
  void aProductNeverGivesLessThanTheMemberWasShown() {
    var id = product();

    var price = assertThrows(DomainException.class, () -> sales.sell(seller, session, "PARTNER",
        invoice(List.of(new LineRequest(id, 1, 9_001L, null)))));
    var points = assertThrows(DomainException.class, () -> sales.sell(seller, session, "PARTNER",
        invoice(List.of(new LineRequest(id, 1, null, 199L)))));

    assertEquals("DISCOUNT_BELOW_MINIMUM", price.code());
    assertEquals("POINTS_BELOW_MINIMUM", points.code());
    verify(repository, never()).insertSale(any(), any());
  }

  @Test
  void changingAProductsPriceNeedsTheFreeSaleRight() {
    var id = product();
    var partner = new PartnerRef(partnerId, "ACTIVE", "متجر", BigDecimal.TEN, PartnerTier.REGULAR, null);
    var store = new StoreRef(storeId, partnerId, "متجر", "ACTIVE");
    when(sellers.of(seller, session, "PARTNER")).thenReturn(
        new Sellers.Seller(seller, partner, false, Map.of(storeId, store), Set.of(Sellers.SCAN, Sellers.SELL)));

    assertThrows(DomainException.class, () -> sales.sell(seller, session, "PARTNER",
        invoice(List.of(new LineRequest(id, 1, 8_000L, null)))));
    verify(repository, never()).insertSale(any(), any());

    sales.sell(seller, session, "PARTNER", invoice(List.of(new LineRequest(id, 1))));
    verify(repository).insertSale(any(), any());
  }

  @Test
  void aRetryWithAnotherPriceIsAnotherRequest() {
    var id = product();
    var request = UUID.randomUUID();
    var plain = new SaleRequest(request, scan.id(), SaleKind.PRODUCTS, List.of(new LineRequest(id, 1)), null, null, null);
    var cheaper = new SaleRequest(request, scan.id(), SaleKind.PRODUCTS,
        List.of(new LineRequest(id, 1, 8_000L, null)), null, null, null);

    assertNotEquals(SaleService.digest(plain), SaleService.digest(cheaper));
  }

  @Test
  void aServiceAloneNeedsNoProductAndTouchesNoStock() {
    sales.sell(seller, session, "PARTNER", invoice(null, new FreeLineRequest("تركيب", 50_000L, null, null)));

    verify(repository).insertSale(any(), any());
    verifyNoInteractions(products);
  }

  /** Owner decision 2027-01-01: on a service the seller's own discount and points are taken as typed. */
  @Test
  void aFreeLineTakesWhatTheSellerTyped() {
    sales.sell(seller, session, "PARTNER",
        invoice(null, new FreeLineRequest("تركيب", 50_000L, BigDecimal.ZERO, 0L)));

    var sale = ArgumentCaptor.forClass(Sale.class);
    verify(repository).insertSale(sale.capture(), any());
    assertEquals(50_000, sale.getValue().netAmount(), "below the partner's 10%");
    assertEquals(0, sale.getValue().points(), "below the 2% of the tier");
  }

  @Test
  void aFreeLineStillNeedsAPossiblePrice() {
    var discount = assertThrows(DomainException.class, () -> sales.sell(seller, session, "PARTNER",
        invoice(null, new FreeLineRequest("تركيب", 50_000L, new BigDecimal("100.5"), null))));
    var points = assertThrows(DomainException.class, () -> sales.sell(seller, session, "PARTNER",
        invoice(null, new FreeLineRequest("تركيب", 50_000L, null, Long.MAX_VALUE))));

    assertEquals("INVALID_AMOUNT", discount.code());
    assertEquals("INVALID_AMOUNT", points.code(), "two such lines would overflow the total");
    verify(repository, never()).insertSale(any(), any());
    verifyNoInteractions(carts);
  }

  /** Owner decision 2026-12-29: the seller has no five-minute limit; only a scan left for a whole day is refused. */
  @Test
  void anInvoiceCanBeFinishedHoursAfterTheScan() {
    scannedAgo(Duration.ofHours(23));

    sales.sell(seller, session, "PARTNER", invoice(null, new FreeLineRequest("تركيب", 50_000L, null, null)));

    verify(repository).insertSale(any(), any());
  }

  @Test
  void aScanLeftForADayIsRefused() {
    scannedAgo(Duration.ofHours(24));

    var late = assertThrows(DomainException.class, () -> sales.sell(seller, session, "PARTNER",
        invoice(null, new FreeLineRequest("تركيب", 50_000L, null, null))));

    assertEquals("SCAN_EXPIRED", late.code());
    verify(repository, never()).insertSale(any(), any());
  }

  private void scannedAgo(Duration age) {
    var at = NOW.minus(age);
    when(repository.lockScan(scan.id())).thenReturn(Optional.of(new Scan(scan.id(), partnerId, storeId, holder, cardId,
        ScanMethod.CARD, seller, at, at.plus(SCAN_WINDOW), null, null)));
  }
}
