package com.jovx.api.notifications.service;

import static com.jovx.api.common.i18n.TestTexts.containing;
import static com.jovx.api.common.i18n.TestTexts.reading;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.StoreLogoReviewed;
import java.time.*;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

/** What the partner owner is told when administration decides on a store's new logo. */
class PartnerEventsTest {
  private static final Instant NOW = Instant.parse("2026-12-23T09:00:00Z");
  private final Notifier notifier = mock(Notifier.class);
  private final PartnerEvents events =
      new PartnerEvents(mock(AdminNotifier.class), notifier, Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID owner = UUID.randomUUID(), store = UUID.randomUUID();

  @Test
  void anApprovalAndARefusalWithItsReasonAreRaisedForTheOwnerOnly() {
    events.logoReviewed(new StoreLogoReviewed(owner, store, "متجر", true, null));
    verify(notifier).notify(eq(owner), eq(Notifier.STORE_LOGO_REVIEWED), reading("قُبل شعار متجرك"), containing("متجر"),
        eq(Map.of("storeId", store.toString())), eq(NOW));
    events.logoReviewed(new StoreLogoReviewed(owner, store, "متجر", false, "الصورة غير واضحة"));
    verify(notifier).notify(eq(owner), eq(Notifier.STORE_LOGO_REVIEWED), reading("رُفض شعار متجرك"),
        containing("الصورة غير واضحة"), eq(Map.of("storeId", store.toString())), eq(NOW));
    verifyNoMoreInteractions(notifier);
  }
}
