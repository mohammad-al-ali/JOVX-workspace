package com.jovx.api.sales.service;

import static com.jovx.api.sales.service.Sellers.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.Households;
import com.jovx.api.sales.dto.SalesDtos.*;
import com.jovx.api.sales.model.SalesModels;
import com.jovx.api.sales.model.SalesModels.*;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.partners.api.PartnerLookup;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.*;
import java.util.regex.Pattern;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Receipts, history and the dashboard (decisions 39-41). The owner sees every store; an employee sees
 * the sales of its stores with "sale.read.branch", otherwise only its own sales with "sale.read.own".
 */
@Service
@Profile("local-postgres")
public class SalesReadService {
  private static final Set<Integer> PERIODS = Set.of(1, 7, 30);
  /** The roles that share a membership card. */
  private static final Set<String> SAVERS = Set.of("MEMBER", "FAMILY_MEMBER");
  /** The longest purchases search text, as the public stores search. */
  static final int MAX_TEXT = 100;
  private static final Pattern DAY = Pattern.compile("\\d{4}-\\d{2}-\\d{2}");
  private final SalesRepository repository;
  private final Sellers sellers;
  private final SaleViews views;
  private final ActorAccess actors;
  private final Households households;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final PartnerLookup partners;

  public SalesReadService(
      SalesRepository repository, Sellers sellers, SaleViews views, ActorAccess actors, Households households,
      @Qualifier("salesTransactions") TransactionTemplate tx, Clock clock, PartnerLookup partners) {
    this.repository = repository; this.sellers = sellers; this.views = views; this.actors = actors;
    this.households = households; this.tx = tx; this.clock = clock; this.partners = partners;
  }

  public List<SaleView> history(
      UUID actor, UUID sid, String role, UUID storeId, Integer days, String status, int offset, int limit) {
    if (days != null && !PERIODS.contains(days)) throw fail(Kind.INVALID, "INVALID_PERIOD");
    SaleStatus only = status(status);
    return tx.execute(s -> {
      var scope = readScope(sellers.of(actor, sid, role), storeId);
      var since = days == null ? null : Rules.since(clock.instant(), days);
      var sales = repository.sales(scope, since, only, offset, limit);
      return views.sales(sales, repository.lines(sales.stream().map(Sale::id).toList()));
    });
  }

  public SaleView receipt(UUID actor, UUID sid, String role, UUID saleId) {
    return tx.execute(s -> {
      var scope = readScope(sellers.of(actor, sid, role), null);
      var sale = repository.sale(saleId).filter(x -> visible(x, scope))
          .orElseThrow(() -> fail(Kind.NOT_FOUND, "SALE_NOT_FOUND"));
      return views.sale(sale, repository.lines(sale.id()));
    });
  }

  public SalesSummary summary(UUID actor, UUID sid, String role, UUID storeId, int days) {
    if (!PERIODS.contains(days)) throw fail(Kind.INVALID, "INVALID_PERIOD");
    return tx.execute(s -> {
      var seller = sellers.of(actor, sid, role);
      Scope scope;
      if (seller.may(REPORT_PARTNER)) scope = new Scope(seller.partner().id(), null, null);
      else if (seller.may(REPORT_STORES)) scope = new Scope(seller.partner().id(), seller.stores().keySet(), null);
      else throw fail(Kind.FORBIDDEN, "FORBIDDEN");
      scope = narrow(scope, storeId);
      var since = Rules.since(clock.instant(), days);
      var t = repository.totals(scope, since);
      var top = repository.topProducts(scope, since, 5).stream()
          .map(p -> new TopProductView(p.productId(), p.name(), p.quantity(), p.net())).toList();
      return new SalesSummary(days, since, t.sales(), t.customers(), t.gross(), t.discount(), t.net(), t.points(), top,
          daily(repository.daily(scope, since), since, days));
    });
  }

  /** One entry per Damascus day of the period, oldest first; a day without sales reads zero. */
  private static List<DailySalesView> daily(List<DailySales> sold, Instant since, int days) {
    var byDay = new HashMap<LocalDate, DailySales>();
    sold.forEach(d -> byDay.put(d.date(), d));
    LocalDate first = since.atZone(SalesModels.DAMASCUS).toLocalDate();
    return first.datesUntil(first.plusDays(days)).map(date -> {
      var d = byDay.get(date);
      return d == null ? new DailySalesView(date, 0, 0) : new DailySalesView(date, d.sales(), d.net());
    }).toList();
  }

  private static SaleStatus status(String value) {
    if (value == null || value.isBlank()) return null;
    for (var s : SaleStatus.values()) if (s.name().equals(value)) return s;
    throw fail(Kind.INVALID, "INVALID_QUERY");
  }

  /**
   * The reader's receipts, searched, limited to Damascus days and ordered (owner decisions 2026-12-08). The card
   * holder reads every sale of the card; a family account only the sales started by its own QR code, as on
   * {@link #memberSavings}. Every bad value is INVALID_QUERY, except from after to: INVALID_PERIOD. The totals
   * are lifetime figures over the same sales, without cancelled ones; matching counts the filtered sales before
   * paging.
   */
  public MemberPurchases memberPurchases(
      UUID actor, UUID sid, String role, String q, String from, String to, String sort, int offset, int limit) {
    if (!SAVERS.contains(role)) throw fail(Kind.FORBIDDEN, "FORBIDDEN");
    String text = q == null || q.isBlank() ? null : q.strip();
    if (text != null && (text.length() > MAX_TEXT || text.chars().anyMatch(c -> c < 0x20 || c == 0x7F)))
      throw fail(Kind.INVALID, "INVALID_QUERY");
    LocalDate first = day(from), last = day(to);
    if (first != null && last != null && first.isAfter(last)) throw fail(Kind.INVALID, "INVALID_PERIOD");
    PurchaseSort order = sort(sort);
    return tx.execute(s -> {
      actors.requireRole(actor, sid, role);
      var household = households.of(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      UUID card = household.holder();
      UUID buyer = card.equals(actor) ? null : actor;
      var filter = new PurchaseFilter(text, text == null ? Set.of() : partners.partnersNamed(text),
          first == null ? null : first.atStartOfDay(SalesModels.DAMASCUS).toInstant(),
          last == null ? null : last.plusDays(1).atStartOfDay(SalesModels.DAMASCUS).toInstant(), order);
      var sales = repository.memberSales(card, buyer, filter, offset, limit);
      long[] totals = buyer == null ? repository.memberTotals(card) : repository.buyerTotals(card, buyer);
      return new MemberPurchases(totals[0], totals[1], totals[2],
          views.sales(sales, repository.lines(sales.stream().map(Sale::id).toList())),
          repository.memberMatching(card, buyer, filter));
    });
  }

  /** A calendar day written YYYY-MM-DD, or null when absent or blank. */
  private static LocalDate day(String value) {
    if (value == null || value.isBlank()) return null;
    if (!DAY.matcher(value).matches()) throw fail(Kind.INVALID, "INVALID_QUERY");
    try {
      return LocalDate.parse(value);
    } catch (DateTimeParseException e) {
      throw fail(Kind.INVALID, "INVALID_QUERY");
    }
  }

  private static PurchaseSort sort(String value) {
    if (value == null || value.isBlank()) return PurchaseSort.NEWEST;
    for (var s : PurchaseSort.values()) if (s.name().equals(value)) return s;
    throw fail(Kind.INVALID, "INVALID_QUERY");
  }

  /**
   * What the household saved with the holder's card (owner decisions 2026-11-29). A sale started by a
   * family account's QR code is that account's own; every other sale, the printed card included, is the
   * holder's. The holder lists every purchase of the card, a family account only its own.
   */
  public MemberSavings memberSavings(UUID actor, UUID sid, String role, int offset, int limit) {
    if (!SAVERS.contains(role)) throw fail(Kind.FORBIDDEN, "FORBIDDEN");
    return tx.execute(s -> {
      actors.requireRole(actor, sid, role);
      var household = households.of(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
      boolean holder = household.holder().equals(actor);
      long family = repository.memberTotals(household.holder())[1];
      long[] own = repository.buyerTotals(household.holder(), holder ? null : actor);
      var sales = holder ? repository.memberCompletedSales(actor, offset, limit)
          : repository.buyerCompletedSales(household.holder(), actor, offset, limit);
      return new MemberSavings(holder, household.size(), family, own[1], own[0],
          views.sales(sales, repository.lines(sales.stream().map(Sale::id).toList())));
    });
  }

  private static Scope readScope(Sellers.Seller seller, UUID storeId) {
    Scope scope;
    if (seller.owner()) scope = new Scope(seller.partner().id(), null, null);
    else if (seller.may(READ_STORES)) scope = new Scope(seller.partner().id(), seller.stores().keySet(), null);
    else if (seller.may(READ_OWN)) scope = new Scope(seller.partner().id(), null, seller.account());
    else throw fail(Kind.FORBIDDEN, "FORBIDDEN");
    return narrow(scope, storeId);
  }

  /** An optional store filter can only narrow what the reader may already see. */
  private static Scope narrow(Scope scope, UUID storeId) {
    if (storeId == null) return scope;
    if (scope.stores() != null && !scope.stores().contains(storeId)) throw fail(Kind.NOT_FOUND, "STORE_NOT_FOUND");
    return new Scope(scope.partnerId(), Set.of(storeId), scope.seller());
  }

  private static boolean visible(Sale sale, Scope scope) {
    return sale.partnerId().equals(scope.partnerId())
        && (scope.stores() == null || scope.stores().contains(sale.storeId()))
        && (scope.seller() == null || scope.seller().equals(sale.sellerId()));
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
