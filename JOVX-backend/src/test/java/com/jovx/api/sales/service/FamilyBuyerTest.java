package com.jovx.api.sales.service;

import static com.jovx.api.common.i18n.TestTexts.arabic;
import static com.jovx.api.common.i18n.TestTexts.containing;
import static com.jovx.api.common.i18n.TestTexts.reading;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.catalog.api.ProductSales;
import com.jovx.api.common.DomainException;
import com.jovx.api.membership.api.Households;
import com.jovx.api.membership.api.Households.Household;
import com.jovx.api.membership.api.MemberScans;
import com.jovx.api.membership.api.MemberScans.ScannedMember;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerLookup.StoreRef;
import com.jovx.api.points.api.PointsCredits;
import com.jovx.api.points.api.PointsDebits;
import com.jovx.api.sales.dto.SalesDtos.SaleRequest;
import com.jovx.api.sales.dto.SalesDtos.ScanRequest;
import com.jovx.api.sales.model.SalesModels.*;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.wallets.api.WalletCredits;
import com.jovx.api.wallets.api.WalletDebits;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * A family account buys with its own QR code (owner decisions 2026-11-30): the sale names it as the
 * buyer, the points go to the card holder, the receipt goes to the buyer only, and either of the two answers
 * a cancellation request.
 */
class FamilyBuyerTest {
  private static final Instant NOW = Instant.parse("2026-11-30T09:00:00Z");
  private final SalesRepository repository = mock(SalesRepository.class);
  private final Sellers sellers = mock(Sellers.class);
  private final MemberScans scans = mock(MemberScans.class);
  private final WalletDebits wallets = mock(WalletDebits.class);
  private final WalletCredits returns = mock(WalletCredits.class);
  private final PointsCredits credits = mock(PointsCredits.class);
  private final PointsDebits debits = mock(PointsDebits.class);
  private final SaleViews views = mock(SaleViews.class);
  private final Notifier notifier = mock(Notifier.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final Households households = mock(Households.class);
  private final com.jovx.api.security.api.AccountDirectory directory = mock(com.jovx.api.security.api.AccountDirectory.class);
  private final SaleEvents events = new SaleEvents(notifier, partners, directory);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final SaleService sales = new SaleService(repository, sellers, scans, mock(ProductSales.class), wallets,
      credits, views, events, mock(CartService.class), tx, clock);
  private final SaleCancellationService cancellations = new SaleCancellationService(repository, sellers, actors, debits,
      returns, mock(ProductSales.class), views, events, tx, clock, scans, households);

  private final UUID holder = UUID.randomUUID();
  private final UUID sara = UUID.randomUUID();
  private final UUID omar = UUID.randomUUID();
  private final UUID seller = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID partnerId = UUID.randomUUID();
  private final UUID storeId = UUID.randomUUID();
  private final UUID cardId = UUID.randomUUID();

  @BeforeEach
  void aSellerOfAnActivePartner() {
    var partner = mock(PartnerRef.class);
    when(partner.id()).thenReturn(partnerId);
    when(partner.active()).thenReturn(true);
    when(partner.minimumDiscountPercent()).thenReturn(java.math.BigDecimal.TEN);
    when(partner.tier()).thenReturn(com.jovx.api.partners.api.PartnerTier.REGULAR);
    var store = mock(StoreRef.class);
    when(store.id()).thenReturn(storeId);
    when(store.active()).thenReturn(true);
    when(sellers.of(seller, session, "PARTNER"))
        .thenReturn(new Sellers.Seller(seller, partner, true, Map.of(storeId, store), Set.of()));
    when(wallets.debitSalePoints(any(), anyLong(), any(), any(), any())).thenReturn(true);
    when(households.of(sara)).thenReturn(Optional.of(new Household(holder, List.of(sara, omar))));
  }

  private ScannedMember scanned(UUID presentedBy) {
    return new ScannedMember(holder, cardId, "JVX-000001", "•••• 1234", true, true, presentedBy);
  }

  private Sale sale(UUID buyer) {
    return new Sale(UUID.randomUUID(), UUID.randomUUID(), "digest", partnerId, storeId, holder, cardId,
        UUID.randomUUID(), SaleKind.FREE, "SYP", 100_000, 10_000, 90_000, java.math.BigDecimal.TEN, 50, seller, NOW,
        SaleStatus.COMPLETED, null, buyer, null);
  }

  @Test
  void aSaleThatEarnedNoPointsSaysNothingAboutPoints() {
    var noPoints = new Sale(UUID.randomUUID(), UUID.randomUUID(), "digest", partnerId, storeId, holder, cardId,
        UUID.randomUUID(), SaleKind.FREE, "SYP", 100_000, 10_000, 90_000, java.math.BigDecimal.TEN, 0, seller, NOW,
        SaleStatus.COMPLETED, null, null, null);
    events.saleCompleted(noPoints);
    verify(notifier).notify(eq(holder), eq(Notifier.SALE_RECEIPT), any(),
        argThat(body -> !arabic(body).contains("نقطة") && arabic(body).endsWith(".")), argThat(d -> "0".equals(d.get("points"))), any());
  }

  @Test
  void aScannedFamilyCodeIsRememberedAsTheBuyerAndThePrintedCardIsTheHolder() {
    when(scans.consumeQr("JX2.sara", NOW)).thenReturn(Optional.of(scanned(sara)));
    sales.scan(seller, session, "PARTNER", new ScanRequest(storeId, "JX2.sara"));
    verify(repository).insertScan(argThat(s -> sara.equals(s.buyer()) && s.memberAccount().equals(holder)));

    when(scans.byCard("CARD-1234")).thenReturn(Optional.of(scanned(null)));
    when(scans.holdForSale(cardId)).thenReturn(Optional.of(scanned(null)));
    sales.scan(seller, session, "PARTNER", new ScanRequest(storeId, "CARD-1234"));
    verify(repository).insertScan(argThat(s -> s.buyer() == null && s.method() == ScanMethod.CARD));
  }

  @Test
  void aCodeThePhoneMadeOfflineIsScannedLikeTheOnlineOneAndNeverReadAsAPrintedCard() {
    String offline = "JX3.ABEiM0RVZncDi-Xg8BVl_iiJ0MSqr-DbdJrXxg";
    when(scans.consumeQr(offline, NOW)).thenReturn(Optional.of(scanned(sara)));
    sales.scan(seller, session, "PARTNER", new ScanRequest(storeId, " " + offline + " "));
    verify(repository).insertScan(argThat(s -> sara.equals(s.buyer()) && s.memberAccount().equals(holder)
        && s.method() == ScanMethod.QR));

    when(scans.consumeQr("JX3.forged", NOW)).thenReturn(Optional.empty());
    var refused = assertThrows(com.jovx.api.common.DomainException.class,
        () -> sales.scan(seller, session, "PARTNER", new ScanRequest(storeId, "JX3.forged")));
    assertEquals("MEMBER_SCAN_INVALID", refused.code());
    verify(scans, never()).byCard("JX3.forged");
  }

  @Test
  void theSaleNamesTheBuyerThePointsGoToTheHolderAndTheReceiptToTheBuyerOnly() {
    var scan = new Scan(UUID.randomUUID(), partnerId, storeId, holder, cardId, ScanMethod.QR, seller, NOW,
        NOW.plusSeconds(300), null, sara);
    when(repository.lockScan(scan.id())).thenReturn(Optional.of(scan));
    when(scans.holdForSale(cardId)).thenReturn(Optional.of(scanned(null)));
    when(scans.holdPresenter(sara, holder)).thenReturn(true);
    SaleViewFixture.receiptsOf(views);

    sales.sell(seller, session, "PARTNER",
        new SaleRequest(UUID.randomUUID(), scan.id(), SaleKind.FREE, null, 100_000L, null, null));

    var stored = ArgumentCaptor.forClass(Sale.class);
    verify(repository).insertSale(stored.capture(), any());
    assertEquals(sara, stored.getValue().buyer());
    assertEquals(holder, stored.getValue().memberAccount());
    assertEquals(sara, stored.getValue().boughtBy());
    verify(credits).credit(eq(holder), eq(stored.getValue().points()), eq("SALE"), any(), eq(NOW));
    verify(credits, never()).credit(eq(sara), anyLong(), any(), any(), any());

    var body = ArgumentCaptor.forClass(LocalizedText.class);
    verify(notifier).notify(eq(sara), eq(Notifier.SALE_RECEIPT), any(), body.capture(), any(), any());
    assertTrue(arabic(body.getValue()).contains("نقطة إلى رصيد صاحب البطاقة"), "the points went to the holder: " + body.getValue());
    // The holder gets only the points notice of 2026-12-17, never the buyer's receipt.
    verify(notifier).notify(eq(holder), eq(Notifier.SALE_RECEIPT), any(), argThat(t -> arabic(t).startsWith("أضيفت")), any(), any());
    verify(notifier, times(2)).notify(any(), any(), any(), any(), any(), any());
  }

  @Test
  void aFamilyAccountRemovedBetweenTheScanAndTheInvoiceBuysNothing() {
    var scan = new Scan(UUID.randomUUID(), partnerId, storeId, holder, cardId, ScanMethod.QR, seller, NOW,
        NOW.plusSeconds(300), null, sara);
    when(repository.lockScan(scan.id())).thenReturn(Optional.of(scan));
    when(scans.holdForSale(cardId)).thenReturn(Optional.of(scanned(null)));

    var failure = assertThrows(DomainException.class, () -> sales.sell(seller, session, "PARTNER",
        new SaleRequest(UUID.randomUUID(), scan.id(), SaleKind.FREE, null, 100_000L, null, null)));

    assertEquals("FAMILY_ACCOUNT_REMOVED", failure.code());
    verify(repository, never()).insertSale(any(), any());
    verifyNoInteractions(credits, wallets, notifier);
  }

  @Test
  void theHoldersOwnPurchaseKeepsItsReceiptWithThePoints() {
    events.saleCompleted(sale(null));
    var body = ArgumentCaptor.forClass(LocalizedText.class);
    verify(notifier).notify(eq(holder), eq(Notifier.SALE_RECEIPT), any(), body.capture(), any(), any());
    assertTrue(arabic(body.getValue()).contains("50 نقطة إلى رصيدك"), arabic(body.getValue()));
    verify(notifier).notify(eq(holder), eq(Notifier.SALE_RECEIPT), any(), any(),
        argThat(d -> "SELF".equals(d.get("pointsFor")) && "50".equals(d.get("points"))), any());
    verifyNoMoreInteractions(notifier);
  }

  @Test
  void aFamilyPurchaseTellsTheHolderWhoseBasketAddedThePoints() {
    when(directory.summaries(List.of(sara))).thenReturn(Map.of(sara,
        new com.jovx.api.security.api.AccountDirectory.AccountSummary(sara, "سارة", "+12025550101", "ACTIVE", NOW)));
    events.saleCompleted(sale(sara));
    var body = ArgumentCaptor.forClass(LocalizedText.class);
    // Owner decision 2026-12-19: the buyer's receipt names the points and says whose balance they joined.
    verify(notifier).notify(eq(sara), eq(Notifier.SALE_RECEIPT), any(),
        containing("50 نقطة إلى رصيد صاحب البطاقة"),
        argThat(d -> "HOLDER".equals(d.get("pointsFor")) && "50".equals(d.get("points"))
            && d.containsKey("paid") && d.containsKey("saved")), any());
    verify(notifier).notify(eq(holder), eq(Notifier.SALE_RECEIPT), any(), body.capture(),
        argThat(d -> "SELF".equals(d.get("pointsFor")) && "50".equals(d.get("points")) && !d.containsKey("paid")), any());
    assertEquals("أضيفت 50 نقطة إلى رصيدك من شراء سارة.", arabic(body.getValue()));
    verifyNoMoreInteractions(notifier);
  }

  @Test
  void theHolderIsToldNothingExtraForHisOwnPurchaseOrAFamilyPurchaseWithoutPoints() {
    events.saleCompleted(sale(null));
    verify(notifier, times(1)).notify(any(), any(), any(), any(), any(), any());
    verifyNoInteractions(directory);
  }

  @Test
  void aRemovedBuyerIsNamedAsAFamilyMemberNotAsThePlaceholder() {
    when(directory.summaries(List.of(sara))).thenReturn(Map.of(sara,
        new com.jovx.api.security.api.AccountDirectory.AccountSummary(sara, "حساب محذوف", null, "DELETED", NOW)));
    events.saleCompleted(sale(sara));
    verify(notifier).notify(eq(holder), eq(Notifier.SALE_RECEIPT), any(),
        reading("أضيفت 50 نقطة إلى رصيدك من شراء أحد أفراد العائلة."), any(), any());
  }

  @Test
  void aCancellationRequestReachesTheHolderAndTheFamilyBuyerStillInTheHousehold() {
    var bought = sale(sara);
    var request = new Cancellation(UUID.randomUUID(), bought.id(), seller, NOW, NOW.plusSeconds(3600),
        CancellationStatus.PENDING, null, null);
    events.cancellationRequested(bought, request, true);
    verify(notifier).notify(eq(holder), eq(Notifier.SALE_CANCEL_REQUESTED), any(), any(), any(), any());
    verify(notifier).notify(eq(sara), eq(Notifier.SALE_CANCEL_REQUESTED), any(), any(), any(), any());

    clearInvocations(notifier);
    events.cancellationRequested(bought, request, false);
    events.cancellationRequested(sale(null), request, false);
    verify(notifier, times(2)).notify(eq(holder), any(), any(), any(), any(), any());
    verify(notifier, never()).notify(eq(sara), any(), any(), any(), any(), any());
  }

  private Cancellation pending(Sale bought) {
    var request = new Cancellation(UUID.randomUUID(), bought.id(), seller, NOW.minusSeconds(60), NOW.plusSeconds(3600),
        CancellationStatus.PENDING, null, null);
    when(repository.cancellation(request.id())).thenReturn(Optional.of(request));
    when(repository.lockCancellation(request.id())).thenReturn(Optional.of(request));
    when(repository.lockSale(bought.id())).thenReturn(Optional.of(bought));
    when(repository.sale(bought.id())).thenReturn(Optional.of(bought));
    when(debits.debit(any(), anyLong(), any(), any(), any())).thenReturn(true);
    return request;
  }

  @Test
  void theFamilyBuyerAcceptsAndThePointsLeaveTheHolder() {
    var bought = sale(sara);
    var request = pending(bought);

    cancellations.decide(sara, session, "FAMILY_MEMBER", request.id(), true);

    verify(actors).requireRole(sara, session, "FAMILY_MEMBER");
    verify(debits).debit(eq(holder), eq(50L), eq("SALE_CANCELLED"), eq(bought.id()), eq(NOW));
    verify(debits, never()).debit(eq(sara), anyLong(), any(), any(), any());
    verify(repository).markCancelled(bought.id(), NOW);
    verify(repository).decide(request.id(), CancellationStatus.ACCEPTED, NOW);
  }

  @Test
  void theHolderAnswersForASaleAFamilyAccountBought() {
    var bought = sale(sara);
    var request = pending(bought);
    cancellations.decide(holder, session, "MEMBER", request.id(), false);
    verify(repository).decide(request.id(), CancellationStatus.REJECTED, NOW);
    verifyNoInteractions(debits);
  }

  @Test
  void anotherFamilyAccountAndTheHoldersOwnSalesAreNotAFamilyAccountsToAnswer() {
    var saras = pending(sale(sara));
    var failure = assertThrows(DomainException.class,
        () -> cancellations.decide(omar, session, "FAMILY_MEMBER", saras.id(), true));
    assertEquals("CANCEL_REQUEST_NOT_FOUND", failure.code());

    var holders = pending(sale(null));
    assertEquals("CANCEL_REQUEST_NOT_FOUND", assertThrows(DomainException.class,
        () -> cancellations.decide(sara, session, "FAMILY_MEMBER", holders.id(), true)).code());
    verifyNoInteractions(debits);
    verify(repository, never()).decide(any(), any(), any());
  }

  @Test
  void eachSideListsTheRequestsItMayAnswer() {
    cancellations.awaiting(sara, session, "FAMILY_MEMBER");
    verify(repository).salesAwaitingBuyer(sara, NOW);
    cancellations.awaiting(holder, session, "MEMBER");
    verify(repository).salesAwaitingMember(holder, NOW);
    assertThrows(DomainException.class, () -> cancellations.awaiting(seller, session, "PARTNER"));
  }
}
