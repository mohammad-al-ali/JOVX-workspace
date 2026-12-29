package com.jovx.api.wallets.service;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.wallets.model.WalletModels.*;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class WalletEventsTest {
  private static final Instant NOW = Instant.parse("2026-12-29T09:00:00Z");
  private final AdminNotifier admins = mock(AdminNotifier.class);
  private final WalletEvents events = new WalletEvents(mock(Notifier.class), mock(PartnerLookup.class), admins);

  @Test
  void aRequestTellsThoseWhoDecideItWhoAsksForHowMuch() {
    for (var kind : RequestKind.values()) {
      var request = mock(WalletRequest.class);
      UUID id = UUID.randomUUID();
      when(request.id()).thenReturn(id);
      when(request.kind()).thenReturn(kind);
      when(request.amount()).thenReturn(5000L);
      events.requested(request, "Shop", NOW);
      verify(admins).toHolders(eq("wallet.manage"), isNull(),
          eq(kind == RequestKind.TOPUP ? Notifier.ADMIN_TOPUP_REQUESTED : Notifier.ADMIN_REFUND_REQUESTED), any(),
          contains("Shop: 5,000"), eq(Map.of("requestId", id.toString())), eq(NOW));
    }
  }
}
