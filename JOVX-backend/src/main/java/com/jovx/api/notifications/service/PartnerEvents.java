package com.jovx.api.notifications.service;

import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerAwaitingActivation;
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
  private final Clock clock;

  PartnerEvents(AdminNotifier admins, Clock clock) {
    this.admins = admins; this.clock = clock;
  }

  @EventListener
  void awaiting(PartnerAwaitingActivation event) {
    admins.toHolders(PERMISSION, event.createdBy(), Notifier.ADMIN_PARTNER_PENDING, "شريك جديد بانتظار التفعيل",
        event.name(), Map.of("partnerId", event.partnerId().toString()), clock.instant());
  }
}
