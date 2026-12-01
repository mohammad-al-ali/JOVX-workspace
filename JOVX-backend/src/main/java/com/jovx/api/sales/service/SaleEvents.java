package com.jovx.api.sales.service;

import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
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

  SaleEvents(Notifier notifier, PartnerLookup partners) {
    this.notifier = notifier; this.partners = partners;
  }

  /**
   * Decision 15: the receipt as a push, to the one who bought only (owner decision 2026-11-30). A family
   * account earns no points, so its text names none.
   */
  void saleCompleted(Sale sale) {
    String paid = "دفعت " + money(sale.netAmount()) + " ووفّرت " + money(sale.discountAmount());
    notifier.notify(sale.boughtBy(), Notifier.SALE_RECEIPT, "شراء من " + store(sale),
        sale.buyer() == null ? paid + "، وأُضيفت " + number(sale.points()) + " نقطة إلى رصيدك." : paid + ".",
        Map.of("saleId", sale.id().toString()), sale.createdAt());
  }

  /**
   * To the card holder, whose points are at stake, and to the family account that bought when it is still
   * in the household: either may answer (owner decision 2026-11-30).
   */
  void cancellationRequested(Sale sale, Cancellation request, boolean buyerStillInHousehold) {
    var data = Map.of("saleId", sale.id().toString(), "cancellationId", request.id().toString());
    String title = store(sale) + " يطلب إلغاء فاتورة";
    notifier.notify(sale.memberAccount(), Notifier.SALE_CANCEL_REQUESTED, title,
        "فاتورة " + money(sale.netAmount()) + ". عند موافقتك تُسحب " + number(sale.points())
            + " نقطة من رصيدك. أمامك 24 ساعة للرد.", data, request.requestedAt());
    if (sale.buyer() != null && buyerStillInHousehold)
      notifier.notify(sale.buyer(), Notifier.SALE_CANCEL_REQUESTED, title,
          "فاتورة " + money(sale.netAmount()) + ". أمامك 24 ساعة للرد.", data, request.requestedAt());
  }

  /** Decision 31: the owning partner, not the employee who sold. */
  void cancellationDecided(Sale sale, Cancellation request, boolean accepted, java.time.Instant now) {
    partners.ownerAccount(sale.partnerId()).ifPresent(owner -> notifier.notify(owner, Notifier.SALE_CANCEL_RESULT,
        accepted ? "أُلغيت فاتورة" : "رفض العضو إلغاء فاتورة",
        accepted
            ? "وافق العضو على إلغاء فاتورة " + money(sale.netAmount()) + " وعادت " + number(sale.points()) + " نقطة إلى محفظتك."
            : "بقيت فاتورة " + money(sale.netAmount()) + " كما هي.",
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
