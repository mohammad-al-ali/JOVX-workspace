package com.jovx.api.sales.service;

import static com.jovx.api.sales.model.SalesModels.*;
import static com.jovx.api.sales.service.Sellers.*;

import com.jovx.api.catalog.api.ProductSales;
import com.jovx.api.catalog.api.ProductSales.SellableProduct;
import com.jovx.api.common.DomainException;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberScans;
import com.jovx.api.membership.api.MemberScans.ScannedMember;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.points.api.PointsCredits;
import com.jovx.api.sales.dto.CartDtos.CartLineView;
import com.jovx.api.sales.dto.SalesDtos.*;
import com.jovx.api.sales.model.SalesModels.*;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.wallets.api.WalletDebits;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Clock;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Scan and sell. A sale is ONE transaction: the wallet debit, the member's points, the stock and the
 * receipt are saved together or not at all (decisions 6-17, 70-73). It is reversed only by a cancellation
 * the member accepts (SaleCancellationService).
 */
@Service
@Profile("local-postgres")
public class SaleService {
  static final String POINTS_KIND = "SALE";
  private final SalesRepository repository;
  private final Sellers sellers;
  private final MemberScans scans;
  private final ProductSales products;
  private final WalletDebits wallets;
  private final PointsCredits points;
  private final SaleViews views;
  private final SaleEvents events;
  private final CartService carts;
  private final TransactionTemplate tx;
  private final Clock clock;

  public SaleService(
      SalesRepository repository, Sellers sellers, MemberScans scans, ProductSales products, WalletDebits wallets,
      PointsCredits points, SaleViews views, SaleEvents events, CartService carts,
      @Qualifier("salesTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.sellers = sellers; this.scans = scans; this.products = products;
    this.wallets = wallets; this.points = points; this.views = views; this.events = events; this.carts = carts;
    this.tx = tx; this.clock = clock;
  }

  public SalesContext context(UUID actor, UUID sid, String role) {
    return tx.execute(s -> {
      var seller = sellers.of(actor, sid, role);
      var stores = seller.stores().values().stream().map(st -> new StoreOption(st.id(), st.name(), st.active())).toList();
      var can = new Abilities(seller.may(SCAN), seller.may(SELL), seller.may(FREE), seller.may(READ_OWN),
          seller.may(READ_STORES), seller.may(REPORT_STORES) || seller.may(REPORT_PARTNER));
      return new SalesContext(seller.partner().name(), seller.partner().active(),
          seller.partner().minimumDiscountPercent(), seller.owner(), stores, can, seller.partner().tier().name(),
          seller.partner().tierExpiresOn(), seller.partner().tier().pointsPercent());
    });
  }

  /** The invoice picker: approved, shown products of one store, at the member price. */
  public List<SellableProductView> sellable(UUID actor, UUID sid, String role, UUID storeId) {
    return tx.execute(s -> {
      var seller = sellers.of(actor, sid, role);
      seller.require(SELL);
      seller.sellingStore(storeId);
      return products.sellableIn(storeId, seller.partner().tier()).stream().map(p -> new SellableProductView(p.id(), p.name(), p.priceAmount(),
          p.memberPrice(), p.currency(), p.points(), p.stock(), p.outOfStock(), p.coverImageUrl())).toList();
    });
  }

  /** Decisions 16, 17: a used/expired QR or an unknown card is refused with one answer. */
  public ScanView scan(UUID actor, UUID sid, String role, ScanRequest r) {
    return tx.execute(s -> {
      var seller = sellers.of(actor, sid, role);
      seller.require(SCAN);
      var store = seller.sellingStore(r.storeId());
      Instant now = clock.instant();
      String code = r.code().strip();
      boolean qr = code.startsWith(MemberScans.QR_PREFIX) || code.startsWith(MemberScans.OFFLINE_PREFIX);
      // Either way the member is held until the scan is stored.
      ScannedMember member = (qr ? scans.consumeQr(code, now)
              : scans.byCard(code).flatMap(found -> scans.holdForSale(found.cardId())))
          .orElseThrow(() -> fail(Kind.INVALID, "MEMBER_SCAN_INVALID"));
      requireCanBuy(member);
      var scan = new Scan(UUID.randomUUID(), seller.partner().id(), store.id(), member.memberAccount(), member.cardId(),
          qr ? ScanMethod.QR : ScanMethod.CARD, actor, now, now.plus(SCAN_WINDOW), null, member.presentedBy());
      repository.insertScan(scan);
      List<CartLineView> cart = seller.may(SELL)
          ? carts.forSale(cartOwner(scan), store.id()) : List.of();
      return new ScanView(scan.id(), store.id(), scan.expiresAt(), views.member(member),
          seller.partner().minimumDiscountPercent(), cart);
    });
  }

  public SaleView sell(UUID actor, UUID sid, String role, SaleRequest r) {
    return tx.execute(s -> {
      var seller = sellers.of(actor, sid, role);
      // An itemised invoice needs each permission only for the kind of line it carries.
      boolean hasProducts = r.lines() != null && !r.lines().isEmpty();
      boolean hasFreeLines = r.freeLines() != null && !r.freeLines().isEmpty();
      if (r.kind() == SaleKind.FREE) seller.require(FREE);
      else {
        if (hasProducts || !hasFreeLines) seller.require(SELL);
        // Setting a price is the free sale's right, whether on a service or on a product.
        if (hasFreeLines || hasProducts && r.lines().stream().anyMatch(LineRequest::changesTerms))
          seller.require(FREE);
      }
      if (r.kind() == SaleKind.FREE && hasFreeLines) throw fail(Kind.INVALID, "INVALID_SALE_LINES");
      String digest = digest(r);
      repository.lockRequest(r.requestId());
      var earlier = repository.byRequest(r.requestId());
      if (earlier.isPresent()) {
        var sale = earlier.get();
        if (!sale.partnerId().equals(seller.partner().id()) || !sale.requestDigest().equals(digest))
          throw fail(Kind.CONFLICT, "REQUEST_ID_REUSED");
        return views.sale(sale, repository.lines(sale.id()));
      }
      Instant now = clock.instant();
      var scan = repository.lockScan(r.scanId())
          .filter(x -> x.partnerId().equals(seller.partner().id()) && x.scannedBy().equals(actor))
          .orElseThrow(() -> fail(Kind.NOT_FOUND, "SCAN_NOT_FOUND"));
      if (scan.consumedAt() != null) throw fail(Kind.CONFLICT, "SCAN_ALREADY_USED");
      if (!now.isBefore(scan.expiresAt())) throw fail(Kind.CONFLICT, "SCAN_EXPIRED");
      seller.sellingStore(scan.storeId());
      // Held to the end of the sale, so an account deletion cannot run between this check and the points.
      requireCanBuy(scans.holdForSale(scan.cardId()).orElseThrow(() -> fail(Kind.CONFLICT, "CARD_NOT_ACTIVE")));
      // The holder may have removed the family account since the scan: a removed account buys nothing.
      if (scan.buyer() != null && !scans.holdPresenter(scan.buyer(), scan.memberAccount()))
        throw fail(Kind.CONFLICT, "FAMILY_ACCOUNT_REMOVED");

      UUID saleId = UUID.randomUUID();
      var lines = new ArrayList<SaleLine>();
      var warnings = new ArrayList<StockWarning>();
      long gross, net, total;
      BigDecimal percent = null;
      if (r.kind() == SaleKind.PRODUCTS) {
        if (hasProducts || !hasFreeLines)
          lines.addAll(productLines(r.lines(), scan.storeId(), seller.partner().tier(), warnings));
        if (hasFreeLines) addFreeLines(lines, r.freeLines(), seller.partner());
        gross = lines.stream().mapToLong(SaleLine::gross).sum();
        if (gross > MAX_AMOUNT) throw fail(Kind.INVALID, "INVALID_AMOUNT");
        net = lines.stream().mapToLong(SaleLine::net).sum();
        total = lines.stream().mapToLong(SaleLine::points).sum();
      } else {
        var price = freePrice(r.grossAmount(), r.discountPercent(), r.points(), seller.partner());
        gross = price.gross();
        percent = price.percent();
        net = price.net();
        total = price.points();
      }
      if (!wallets.debitSalePoints(seller.partner().id(), total, saleId, actor, now))
        throw fail(Kind.CONFLICT, "INSUFFICIENT_WALLET_BALANCE");
      for (var l : lines)
        if (l.productId() != null) products.takeStock(l.productId(), l.quantity(), now);
      // Always the card holder: a family account that buys earns no points (owner decision 2026-11-29).
      points.credit(scan.memberAccount(), total, POINTS_KIND, saleId, now);
      var sale = new Sale(saleId, r.requestId(), digest, seller.partner().id(), scan.storeId(), scan.memberAccount(),
          scan.cardId(), scan.id(), r.kind(), "SYP", gross, gross - net, net, percent, total, actor, now,
          SaleStatus.COMPLETED, null, scan.buyer(), seller.partner().tier().featured() ? seller.partner().tier().name() : null);
      repository.insertSale(sale, lines);
      repository.consumeScan(scan.id(), now);
      carts.clear(cartOwner(scan), scan.storeId());
      events.saleCompleted(sale);
      return views.sale(sale, lines).withStockWarnings(warnings);
    });
  }

  /**
   * Locks products in a fixed order (no deadlock between two invoices) and prices them now. A line that asks for
   * more than the tracked stock holds is allowed (owner decision 2026-12-21) and is added to {@code warnings}.
   */
  private List<SaleLine> productLines(List<LineRequest> requested, UUID storeId, PartnerTier tier,
      List<StockWarning> warnings) {
    if (requested == null || requested.isEmpty() || requested.size() > MAX_LINES) throw fail(Kind.INVALID, "INVALID_SALE_LINES");
    var asked = new LinkedHashMap<UUID, LineRequest>();
    for (var l : requested)
      if (asked.putIfAbsent(l.productId(), l) != null) throw fail(Kind.INVALID, "INVALID_SALE_LINES");
    var locked = new HashMap<UUID, SellableProduct>();
    for (var id : new TreeSet<>(asked.keySet())) {
      var p = products.lockForSale(id, tier).filter(x -> x.storeId().equals(storeId))
          .orElseThrow(() -> fail(Kind.NOT_FOUND, "PRODUCT_NOT_FOUND"));
      if (!p.sellable()) throw fail(Kind.CONFLICT, "PRODUCT_NOT_AVAILABLE");
      if (!"SYP".equals(p.currency())) throw fail(Kind.CONFLICT, "PRODUCT_NOT_AVAILABLE");
      locked.put(id, p);
    }
    var lines = new ArrayList<SaleLine>();
    int no = 1;
    for (var l : asked.values()) {
      var p = locked.get(l.productId());
      // The member was shown the product's price and points: the seller may give more, never less.
      long memberPrice = l.memberPrice() == null ? p.memberPrice() : l.memberPrice();
      if (memberPrice > p.memberPrice()) throw fail(Kind.INVALID, "DISCOUNT_BELOW_MINIMUM");
      long points = l.points() == null ? p.points() : l.points();
      if (points < p.points()) throw fail(Kind.INVALID, "POINTS_BELOW_MINIMUM");
      lines.add(new SaleLine(no++, p.id(), p.name(), p.priceAmount(), memberPrice, points, l.quantity()));
      // In the order of the request, not of the locks.
      if (p.stock() != null && p.stock() < l.quantity())
        warnings.add(new StockWarning(p.id(), p.name(), l.quantity(), p.stock()));
    }
    if (lines.stream().mapToLong(SaleLine::gross).sum() > MAX_AMOUNT) throw fail(Kind.INVALID, "INVALID_AMOUNT");
    return lines;
  }

  private record FreePrice(long gross, BigDecimal percent, long net, long points) {}

  /**
   * One amount without a product. What the seller leaves out is the partner's agreed discount and tier points; what
   * the seller types is taken as typed, lower or higher (owner decision 2027-01-01, replacing the earlier minimums).
   */
  private static FreePrice freePrice(Long grossAmount, BigDecimal discountPercent, Long points, PartnerRef partner) {
    long gross = grossAmount == null ? 0 : grossAmount;
    if (gross <= 0 || gross > MAX_AMOUNT) throw fail(Kind.INVALID, "INVALID_AMOUNT");
    var percent = discountPercent == null ? partner.minimumDiscountPercent() : discountPercent.stripTrailingZeros();
    if (percent.scale() < 0) percent = percent.setScale(0);
    if (!Rules.validDiscount(percent)) throw fail(Kind.INVALID, "INVALID_AMOUNT");
    long given = points == null ? partner.tier().minimumPoints(gross) : points;
    if (given < 0 || given > MAX_AMOUNT) throw fail(Kind.INVALID, "INVALID_AMOUNT");
    return new FreePrice(gross, percent, gross - Rules.discount(gross, percent), given);
  }

  private static void addFreeLines(List<SaleLine> lines, List<FreeLineRequest> requested, PartnerRef partner) {
    if (lines.size() + requested.size() > MAX_LINES) throw fail(Kind.INVALID, "INVALID_SALE_LINES");
    for (var f : requested) {
      var price = freePrice(f.grossAmount(), f.discountPercent(), f.points(), partner);
      lines.add(new SaleLine(lines.size() + 1, null, f.name().strip(), price.gross(), price.net(), price.points(), 1));
    }
  }

  /** The cart of the account that showed the code: a family account's own, else the card holder's. */
  private static UUID cartOwner(Scan scan) {
    return scan.buyer() != null ? scan.buyer() : scan.memberAccount();
  }

  /** Decisions 50, 55: an ended membership or a stopped card cannot buy. */
  private static void requireCanBuy(ScannedMember m) {
    if (!m.termActive()) throw fail(Kind.CONFLICT, "MEMBERSHIP_EXPIRED");
    if (!m.cardActive()) throw fail(Kind.CONFLICT, "CARD_NOT_ACTIVE");
  }

  /** Same requestId with different content is refused instead of returning another sale. */
  static String digest(SaleRequest r) {
    var text = new StringBuilder(r.kind().name()).append('|').append(r.scanId());
    if (r.kind() == SaleKind.PRODUCTS) {
      if (r.lines() != null)
        r.lines().stream().sorted(Comparator.comparing(LineRequest::productId))
            .forEach(l -> {
              text.append('|').append(l.productId()).append(':').append(l.quantity());
              if (l.changesTerms()) text.append(':').append(l.memberPrice()).append(':').append(l.points());
            });
    } else
      text.append('|').append(r.grossAmount()).append('|')
          .append(r.discountPercent() == null ? "" : r.discountPercent().stripTrailingZeros().toPlainString())
          .append('|').append(r.points());
    // Names are length-prefixed: a name is free text and may hold the separators.
    if (r.freeLines() != null)
      r.freeLines().forEach(f -> text.append("|F").append(f.name().length()).append('~').append(f.name())
          .append(':').append(f.grossAmount()).append(':')
          .append(f.discountPercent() == null ? "" : f.discountPercent().stripTrailingZeros().toPlainString())
          .append(':').append(f.points()));
    try {
      return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(text.toString().getBytes(StandardCharsets.UTF_8)));
    } catch (java.security.NoSuchAlgorithmException ex) {
      throw new IllegalStateException(ex);
    }
  }

  static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
