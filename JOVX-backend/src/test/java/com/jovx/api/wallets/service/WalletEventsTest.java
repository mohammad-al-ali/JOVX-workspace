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
  private final Notifier notifier = mock(Notifier.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final WalletEvents events = new WalletEvents(notifier, partners, admins);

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

  @Test
  void aDecisionIsOneShortSentenceWithTheReasonOfARefusal() {
    UUID owner = UUID.randomUUID(), partner = UUID.randomUUID();
    when(partners.ownerAccount(partner)).thenReturn(java.util.Optional.of(owner));
    decided(partner, RequestKind.TOPUP, true, null);
    decided(partner, RequestKind.TOPUP, false, "لم يصل المبلغ");
    decided(partner, RequestKind.REFUND, true, null);
    decided(partner, RequestKind.REFUND, false, "الرقم غير صحيح");
    said(owner, "تم شحن محفظتك", "لقد حصلت على 5,000 نقطة.");
    said(owner, "تم رفض طلب الشحن", "السبب: لم يصل المبلغ");
    said(owner, "تم قبول طلب الإرجاع", "لقد تم إرجاع 5,000 نقطة من محفظتك.");
    said(owner, "تم رفض طلب الإرجاع", "لقد عادت النقاط إلى محفظتك. السبب: الرقم غير صحيح");
  }

  private void decided(UUID partner, RequestKind kind, boolean approved, String reason) {
    var request = mock(WalletRequest.class);
    when(request.id()).thenReturn(UUID.randomUUID());
    when(request.kind()).thenReturn(kind);
    when(request.amount()).thenReturn(5000L);
    when(request.partnerId()).thenReturn(partner);
    events.decided(request, approved, reason, NOW);
  }

  private void said(UUID owner, String title, String body) {
    verify(notifier).notify(eq(owner), eq(Notifier.WALLET_REQUEST_RESULT), eq(title), eq(body), any(), eq(NOW));
  }
}
