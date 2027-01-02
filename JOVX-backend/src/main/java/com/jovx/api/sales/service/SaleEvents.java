package com.jovx.api.sales.service;

import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.sales.model.SalesModels.*;
import java.util.Map;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/** Notifications raised by sales inside the sale's own transaction (decisions 15, 30, 31). */
@Component
@Profile("local-postgres")
class SaleEvents {
  private final Notifier notifier;
  private final PartnerLookup partners;
  private final AccountDirectory accounts;

  SaleEvents(Notifier notifier, PartnerLookup partners, AccountDirectory accounts) {
    this.notifier = notifier; this.partners = partners; this.accounts = accounts;
  }

  /**
   * Decision 15 as reworded by the owner on 2026-12-31: the points only, in one short sentence; the amounts are on
   * the receipt the notice opens. A family account earns none itself: it hears they went to the card holder, and the
   * holder hears whose purchase it was. A sale too small to earn a point raises nothing. The amounts still travel as
   * data (paid, saved, points, pointsFor) for the 1.0.0 apps, which show them beside the text.
   * Raised once per sale: runs only for a newly inserted one.
   */
  void saleCompleted(Sale sale) {
    if (sale.points() <= 0) return;
    String points = number(sale.points()) + " نقطة";
    var data = Map.of("saleId", sale.id().toString(), "paid", Long.toString(sale.netAmount()),
        "saved", Long.toString(sale.discountAmount()), "points", Long.toString(sale.points()),
        "pointsFor", sale.buyer() == null ? "SELF" : "HOLDER");
    if (sale.buyer() == null) {
      notifier.notify(sale.memberAccount(), Notifier.SALE_RECEIPT, "نقاط جديدة", "لقد حصلت على " + points + ".",
          data, sale.createdAt());
      return;
    }
    notifier.notify(sale.buyer(), Notifier.SALE_RECEIPT, "تم الشراء", "لقد أضفت " + points + " لصاحب البطاقة.",
        data, sale.createdAt());
    var who = accounts.summaries(java.util.List.of(sale.buyer())).get(sale.buyer());
    String name = who == null || "DELETED".equals(who.status()) ? "" : who.name();
    notifier.notify(sale.memberAccount(), Notifier.SALE_RECEIPT, "نقاط جديدة",
        "لقد حصلت على " + points + " من شراء " + (name.isBlank() ? "أحد أفراد العائلة" : name) + ".",
        Map.of("saleId", sale.id().toString(), "points", Long.toString(sale.points()), "pointsFor", "SELF"),
        sale.createdAt());
  }

  /**
   * To the card holder, whose points are at stake, and to the family account that bought when it is still
   * in the household: either may answer (owner decision 2026-11-30). What it costs is on the screen it opens.
   */
  void cancellationRequested(Sale sale, Cancellation request, boolean buyerStillInHousehold) {
    var data = Map.of("saleId", sale.id().toString(), "cancellationId", request.id().toString());
    String title = "طلب إلغاء فاتورة";
    String body = "يريد " + store(sale) + " إلغاء فاتورتك. اضغط للموافقة أو الرفض.";
    notifier.notify(sale.memberAccount(), Notifier.SALE_CANCEL_REQUESTED, title, body, data, request.requestedAt());
    if (sale.buyer() != null && buyerStillInHousehold)
      notifier.notify(sale.buyer(), Notifier.SALE_CANCEL_REQUESTED, title, body, data, request.requestedAt());
  }

  /** Decision 31: the owning partner, not the employee who sold. */
  void cancellationDecided(Sale sale, Cancellation request, boolean accepted, java.time.Instant now) {
    partners.ownerAccount(sale.partnerId()).ifPresent(owner -> notifier.notify(owner, Notifier.SALE_CANCEL_RESULT,
        accepted ? "تم إلغاء الفاتورة" : "لم يتم إلغاء الفاتورة",
        accepted
            ? "لقد عادت " + number(sale.points()) + " نقطة إلى محفظتك."
            : "رفض العضو إلغاء فاتورة " + money(sale.netAmount()) + ".",
        Map.of("saleId", sale.id().toString(), "cancellationId", request.id().toString()), now));
  }

  private String store(Sale sale) {
    return partners.store(sale.storeId()).map(PartnerLookup.StoreRef::name).orElse("JOVX");
  }

  static String money(long amount) {
    return number(amount) + " ل.س";
  }

  static String number(long value) {
    return String.format(java.util.Locale.ROOT, "%,d", value);
  }
}
