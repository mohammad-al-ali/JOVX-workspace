package com.jovx.api.sales.service;

import com.jovx.api.common.i18n.LocalizedText;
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
   * Decision 15: the receipt as a push, to the one who bought (owner decision 2026-11-30). A family account
   * earns no points itself, so its text says they went to the card holder (owner decision 2026-12-19). The
   * amounts also travel as data (paid, saved, points, pointsFor), so the app shows them without parsing text.
   */
  void saleCompleted(Sale sale) {
    var paid = money(sale.netAmount());
    var saved = money(sale.discountAmount());
    notifier.notify(sale.boughtBy(), Notifier.SALE_RECEIPT, LocalizedText.of("notification.sale.receipt.title", store(sale)),
        // A sale that earned no points says nothing about points (owner decision 2026-12-19).
        sale.points() <= 0 ? LocalizedText.of("notification.sale.receipt.body.no-points", paid, saved)
            : LocalizedText.of(sale.buyer() == null ? "notification.sale.receipt.body.own-points"
                : "notification.sale.receipt.body.holder-points", paid, saved, number(sale.points())),
        Map.of("saleId", sale.id().toString(), "paid", Long.toString(sale.netAmount()),
            "saved", Long.toString(sale.discountAmount()), "points", Long.toString(sale.points()),
            "pointsFor", sale.buyer() == null ? "SELF" : "HOLDER"), sale.createdAt());
    // Owner decision 2026-12-17: the holder, whose points grew, learns it was a family member's purchase.
    // Raised once per sale, as the receipt is: saleCompleted runs only for a newly inserted sale.
    if (sale.buyer() != null && sale.points() > 0) {
      var who = accounts.summaries(java.util.List.of(sale.buyer())).get(sale.buyer());
      String name = who == null || "DELETED".equals(who.status()) ? "" : who.name();
      notifier.notify(sale.memberAccount(), Notifier.SALE_RECEIPT, LocalizedText.of("notification.sale.family-points.title"),
          LocalizedText.of("notification.sale.family-points.body", number(sale.points()),
              name.isBlank() ? LocalizedText.of("notification.sale.family-points.unnamed-buyer") : name),
          Map.of("saleId", sale.id().toString(), "points", Long.toString(sale.points()), "pointsFor", "SELF"),
          sale.createdAt());
    }
  }

  /**
   * To the card holder, whose points are at stake, and to the family account that bought when it is still
   * in the household: either may answer (owner decision 2026-11-30).
   */
  void cancellationRequested(Sale sale, Cancellation request, boolean buyerStillInHousehold) {
    var data = Map.of("saleId", sale.id().toString(), "cancellationId", request.id().toString());
    var title = LocalizedText.of("notification.sale.cancel-requested.title", store(sale));
    notifier.notify(sale.memberAccount(), Notifier.SALE_CANCEL_REQUESTED, title,
        LocalizedText.of("notification.sale.cancel-requested.body.holder", money(sale.netAmount()), number(sale.points())),
        data, request.requestedAt());
    if (sale.buyer() != null && buyerStillInHousehold)
      notifier.notify(sale.buyer(), Notifier.SALE_CANCEL_REQUESTED, title,
          LocalizedText.of("notification.sale.cancel-requested.body.buyer", money(sale.netAmount())), data, request.requestedAt());
  }

  /** Decision 31: the owning partner, not the employee who sold. */
  void cancellationDecided(Sale sale, Cancellation request, boolean accepted, java.time.Instant now) {
    partners.ownerAccount(sale.partnerId()).ifPresent(owner -> notifier.notify(owner, Notifier.SALE_CANCEL_RESULT,
        LocalizedText.of(accepted ? "notification.sale.cancel-accepted.title" : "notification.sale.cancel-refused.title"),
        accepted
            ? LocalizedText.of("notification.sale.cancel-accepted.body", money(sale.netAmount()), number(sale.points()))
            : LocalizedText.of("notification.sale.cancel-refused.body", money(sale.netAmount())),
        Map.of("saleId", sale.id().toString(), "cancellationId", request.id().toString()), now));
  }

  private String store(Sale sale) {
    return partners.store(sale.storeId()).map(PartnerLookup.StoreRef::name).orElse("JOVX");
  }

  static LocalizedText money(long amount) {
    return LocalizedText.of("currency.syp", number(amount));
  }

  static String number(long value) {
    return String.format(java.util.Locale.ROOT, "%,d", value);
  }
}
