package com.jovx.api.notifications.service;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerAwaitingActivation;
import com.jovx.api.partners.api.StoreLogoReviewed;
import java.time.Clock;
import java.util.Map;
import org.springframework.context.annotation.Profile;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

/** Tells the staff who can activate partners that one is waiting; the one who registered it already knows. */
@Component
@Profile("local-postgres")
class PartnerEvents {
  static final String PERMISSION = "partner.create";
  private final AdminNotifier admins;
  private final Notifier notifier;
  private final Clock clock;

  PartnerEvents(AdminNotifier admins, Notifier notifier, Clock clock) {
    this.admins = admins; this.notifier = notifier; this.clock = clock;
  }

  /** The partner owner hears that administration approved or refused the new logo of a store (with the reason). */
  @EventListener
  void logoReviewed(StoreLogoReviewed event) {
    var title = LocalizedText.of(event.approved() ? "notification.store-logo.approved.title" : "notification.store-logo.rejected.title");
    var body = event.approved() ? LocalizedText.of("notification.store-logo.approved.body", event.storeName())
        : LocalizedText.of("notification.store-logo.rejected.body", event.storeName(), event.reason());
    notifier.notify(event.ownerAccount(), Notifier.STORE_LOGO_REVIEWED, title, body,
        Map.of("storeId", event.storeId().toString()), clock.instant());
  }

  @EventListener
  void awaiting(PartnerAwaitingActivation event) {
    admins.toHolders(PERMISSION, event.createdBy(), Notifier.ADMIN_PARTNER_PENDING,
        LocalizedText.of("notification.admin.partner-pending.title"),
        LocalizedText.literal(event.name()), Map.of("partnerId", event.partnerId().toString()), clock.instant());
  }
}
