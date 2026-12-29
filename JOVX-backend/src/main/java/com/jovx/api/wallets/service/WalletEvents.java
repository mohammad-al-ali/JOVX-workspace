package com.jovx.api.wallets.service;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.wallets.model.WalletModels.*;
import java.time.Instant;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/** Wallet notifications to the owning partner (decisions 23, 30, 31), inside the caller's transaction. */
@Component
@Profile("local-postgres")
class WalletEvents {
  private final Notifier notifier;
  private final PartnerLookup partners;

  WalletEvents(Notifier notifier, PartnerLookup partners) {
    this.notifier = notifier; this.partners = partners;
  }

  void decided(WalletRequest q, boolean approved, String reason, Instant now) {
    String key = (q.kind() == RequestKind.TOPUP ? "notification.wallet.topup" : "notification.wallet.refund")
        + (approved ? ".approved" : ".rejected");
    var body = approved ? LocalizedText.of(key + ".body", number(q.amount()))
        : reason == null ? LocalizedText.of(key + ".body") : LocalizedText.of(key + ".body.with-reason", reason);
    notifyOwner(q.partnerId(), Notifier.WALLET_REQUEST_RESULT, LocalizedText.of(key + ".title"), body,
        Map.of("requestId", q.id().toString()), now);
  }

  void lowBalance(UUID partnerId, long balance, long threshold, Instant now) {
    notifyOwner(partnerId, Notifier.LOW_BALANCE, LocalizedText.of("notification.wallet.low-balance.title"),
        LocalizedText.of("notification.wallet.low-balance.body", number(balance), number(threshold)),
        Map.of(), now);
  }

  private void notifyOwner(UUID partnerId, String kind, LocalizedText title, LocalizedText body, Map<String, String> data, Instant now) {
    partners.ownerAccount(partnerId).ifPresent(owner -> notifier.notify(owner, kind, title, body, data, now));
  }

  private static String number(long value) {
    return String.format(Locale.ROOT, "%,d", value);
  }
}
