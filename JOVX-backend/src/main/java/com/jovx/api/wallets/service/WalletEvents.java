package com.jovx.api.wallets.service;

import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.wallets.model.WalletModels.*;
import java.time.Instant;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/**
 * Wallet notifications to the owning partner (decisions 23, 30, 31), inside the caller's transaction, and to the
 * administration when a request waits for its decision.
 */
@Component
@Profile("local-postgres")
class WalletEvents {
  private final Notifier notifier;
  private final PartnerLookup partners;
  private final AdminNotifier admins;

  WalletEvents(Notifier notifier, PartnerLookup partners, AdminNotifier admins) {
    this.notifier = notifier; this.partners = partners; this.admins = admins;
  }

  /** Everyone who can decide wallet requests hears that one waits: the partner and the amount. */
  void requested(WalletRequest q, String partnerName, Instant now) {
    boolean topup = q.kind() == RequestKind.TOPUP;
    admins.toHolders(WalletService.ADMIN_PERMISSION, null,
        topup ? Notifier.ADMIN_TOPUP_REQUESTED : Notifier.ADMIN_REFUND_REQUESTED,
        topup ? "طلب شحن محفظة" : "طلب إرجاع نقاط",
        partnerName + ": " + number(q.amount()) + " نقطة.", Map.of("requestId", q.id().toString()), now);
  }

  void decided(WalletRequest q, boolean approved, String reason, Instant now) {
    boolean topup = q.kind() == RequestKind.TOPUP;
    String why = reason == null ? "" : "السبب: " + reason;
    String title = approved ? (topup ? "تم شحن محفظتك" : "تم قبول طلب الإرجاع")
        : (topup ? "تم رفض طلب الشحن" : "تم رفض طلب الإرجاع");
    String body = approved
        ? (topup ? "لقد حصلت على " + number(q.amount()) + " نقطة."
            : "لقد تم إرجاع " + number(q.amount()) + " نقطة من محفظتك.")
        : topup ? (reason == null ? "لم يُشحن شيء." : why) : ("لقد عادت النقاط إلى محفظتك. " + why).strip();
    notifyOwner(q.partnerId(), Notifier.WALLET_REQUEST_RESULT, title, body,
        Map.of("requestId", q.id().toString()), now);
  }

  void lowBalance(UUID partnerId, long balance, Instant now) {
    notifyOwner(partnerId, Notifier.LOW_BALANCE, "رصيدك قليل",
        "بقي لديك " + number(balance) + " نقطة. اشحن محفظتك لتستمر في البيع.",
        Map.of(), now);
  }

  private void notifyOwner(UUID partnerId, String kind, String title, String body, Map<String, String> data, Instant now) {
    partners.ownerAccount(partnerId).ifPresent(owner -> notifier.notify(owner, kind, title, body, data, now));
  }

  private static String number(long value) {
    return String.format(Locale.ROOT, "%,d", value);
  }
}
