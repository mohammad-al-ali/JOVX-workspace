package com.jovx.api.notifications.service;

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
    String title = event.approved() ? "تم قبول شعار متجرك" : "تم رفض شعار متجرك";
    String body = event.approved() ? "شعار «" + event.storeName() + "» يظهر الآن للأعضاء."
        : "شعار «" + event.storeName() + "». السبب: " + event.reason();
    notifier.notify(event.ownerAccount(), Notifier.STORE_LOGO_REVIEWED, title, body,
        Map.of("storeId", event.storeId().toString()), clock.instant());
  }

  @EventListener
  void awaiting(PartnerAwaitingActivation event) {
    admins.toHolders(PERMISSION, event.createdBy(), Notifier.ADMIN_PARTNER_PENDING, "شريك جديد بانتظار التفعيل",
        event.name(), Map.of("partnerId", event.partnerId().toString()), clock.instant());
  }
}
