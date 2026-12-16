package com.jovx.api.notifications.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.notifications.api.MemberAudience;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.dto.NotificationDtos.*;
import com.jovx.api.notifications.model.NotificationModels;
import com.jovx.api.notifications.model.NotificationModels.EventType;
import com.jovx.api.notifications.model.NotificationModels.MessageAudience;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.partners.api.PartnerLookup;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class NotificationEventsTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private final NotificationRepository repository = mock(NotificationRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final NotificationService service =
      new NotificationService(repository, actors, tx, clock, mock(ErasedAccounts.class));
  private final UUID actor = UUID.randomUUID(), sid = UUID.randomUUID(), id = UUID.randomUUID();

  private void report(String role, Map<String, Object> metadata) {
    service.recordEvent(actor, sid, role, id, new EventRequest(EventType.OPENED, metadata));
  }

  @Test
  void theRecipientReportsAndNothingIsMarkedRead() {
    when(repository.holdOwned(actor, id)).thenReturn(true);
    report("MEMBER", null);
    report("PARTNER", Map.of("source", "push"));
    verify(actors).requireRole(actor, sid, "MEMBER");
    verify(actors).requireRole(actor, sid, "PARTNER");
    verify(repository).recordEvent(id, EventType.OPENED, "{}", NOW);
    verify(repository).recordEvent(id, EventType.OPENED, "{\"source\":\"push\"}", NOW);
    verify(repository, never()).markRead(any(), any(), any());
  }

  @Test
  void someoneElsesNotificationAnswersLikeAnUnknownOne() {
    var refused = assertThrows(DomainException.class, () -> report("MEMBER", null));
    assertEquals(Kind.NOT_FOUND, refused.kind());
    assertEquals("NOTIFICATION_NOT_FOUND", refused.code());
    verify(repository, never()).recordEvent(any(), any(), any(), any());
  }

  @Test
  void rolesWithoutAnInboxAreRefusedBeforeAnyLookup() {
    // Partner employees have none (decision 31); administration (SUPER_ADMIN, ADMIN) has one since 2026-12-16; ADMIN_EMPLOYEE cannot sign in yet.
    for (String role : List.of("PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE", "CARD_READER", "UNKNOWN"))
      assertEquals(Kind.FORBIDDEN, assertThrows(DomainException.class, () -> report(role, null)).kind(), role);
    verifyNoInteractions(repository, actors);
  }

  @Test
  void administrationRolesHaveAnInboxWithTheirOwnKinds() {
    when(repository.holdOwned(actor, id)).thenReturn(true);
    for (String role : List.of("SUPER_ADMIN", "ADMIN")) {
      report(role, null);
      verify(actors).requireRole(actor, sid, role);
    }
    when(repository.mutedKinds(actor)).thenReturn(Set.of());
    when(repository.settings()).thenReturn(List.of(
        new NotificationModels.EventSetting("ADMIN_SUPPORT_MESSAGE", NotificationModels.Audience.ADMIN, true),
        new NotificationModels.EventSetting("MEMBER_MESSAGE", NotificationModels.Audience.MEMBER, true)));
    assertEquals(List.of("ADMIN_SUPPORT_MESSAGE"),
        service.preferences(actor, sid, "ADMIN").stream().map(PreferenceView::kind).toList());
  }

  @Test
  void metadataOverTheCapsIsRefusedBeforeTheLookup() {
    var tooLong = new LinkedHashMap<String, Object>();
    for (int i = 0; i < 6; i++) tooLong.put("k" + i, "x".repeat(200));
    // 200 three-byte characters twice: within the character caps, over the byte cap.
    var wide = Map.<String, Object>of("a", "م".repeat(200), "b", "€".repeat(200), "c", "€".repeat(200));
    for (Map<String, Object> metadata : List.<Map<String, Object>>of(tooLong, wide, Map.of("nested", Map.of()))) {
      var refused = assertThrows(DomainException.class, () -> report("MEMBER", metadata));
      assertEquals(Kind.INVALID, refused.kind());
      assertEquals("INVALID_EVENT_METADATA", refused.code());
    }
    verifyNoInteractions(repository);
  }

  @Test
  void theSizeCapCountsTheCompactJsonBytes() {
    when(repository.holdOwned(actor, id)).thenReturn(true);
    // x values of 200, 200, 200, 200 and 188 characters under one-letter keys are exactly 1024 bytes of JSON.
    var metadata = new LinkedHashMap<String, Object>();
    for (String key : List.of("a", "b", "c", "d", "e")) metadata.put(key, "x".repeat(key.equals("e") ? 188 : 200));
    report("MEMBER", metadata);
    metadata.put("e", "x".repeat(189));
    assertThrows(DomainException.class, () -> report("MEMBER", metadata));
    verify(repository, times(1)).recordEvent(any(), any(), any(), any());
  }

  @Test
  void theRequestNeverPrintsItsMetadata() {
    assertFalse(new EventRequest(EventType.CLICKED, Map.of("secret", "value")).toString().contains("secret"));
  }

  @Test
  @SuppressWarnings("unchecked")
  void statisticsCountEachEventOfTheLastSevenDaysAndZeroForTheRest() {
    var admin = new AdminMessageService(repository, service, mock(PartnerLookup.class), mock(ObjectProvider.class),
        mock(AdministrationAccess.class), tx, clock);
    Instant since = NOW.minus(Duration.ofDays(7));
    when(repository.outboxCounts(since)).thenReturn(Map.of("SENT", 4L));
    when(repository.eventCounts(since))
        .thenReturn(Map.of(EventType.OPENED, 3L, EventType.DESTINATION_OPENED, 1L));
    assertEquals(new DeliveryStats(4, 0, 0, 0, new EventCounts(3, 0, 1)), admin.stats(actor, sid));
  }

  private static PartnerLookup.PartnerRef partner(String status) {
    return new PartnerLookup.PartnerRef(UUID.randomUUID(), status, "p", null, null, null);
  }

  @Test
  @SuppressWarnings("unchecked")
  void theConfirmationCountsTheAudienceWithoutSendingAnything() {
    ObjectProvider<MemberAudience> members = mock(ObjectProvider.class);
    when(members.getIfAvailable()).thenReturn(now -> List.of(UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID()));
    var lookup = mock(PartnerLookup.class);
    var active = partner("ACTIVE");
    var closed = partner("SUSPENDED");
    when(lookup.all()).thenReturn(List.of(active, closed));
    when(lookup.ownerAccount(active.id())).thenReturn(Optional.of(UUID.randomUUID()));
    var notifier = mock(Notifier.class);
    var access = mock(AdministrationAccess.class);
    var admin = new AdminMessageService(repository, notifier, lookup, members, access, tx, clock);

    assertEquals(3, admin.audienceSize(actor, sid, MessageAudience.MEMBERS).accounts());
    assertEquals(1, admin.audienceSize(actor, sid, MessageAudience.PARTNERS).accounts(), "active partners only");
    verify(access, times(2)).require(actor, sid, "notification.manage");
    verifyNoInteractions(notifier);
  }

  @Test
  @SuppressWarnings("unchecked")
  void aMessageCountsOnlyThoseItWasRaisedFor() {
    UUID reached = UUID.randomUUID(), skipped = UUID.randomUUID(), request = UUID.randomUUID();
    MemberAudience audience = now -> List.of(reached, skipped);
    ObjectProvider<MemberAudience> members = mock(ObjectProvider.class);
    when(members.getIfAvailable()).thenReturn(audience);
    Notifier notifier = (account, kind, title, body, data, now) -> account.equals(reached);
    var admin = new AdminMessageService(repository, notifier, mock(PartnerLookup.class), members,
        mock(AdministrationAccess.class), tx, clock);

    var sent = admin.send(actor, sid, new AudienceMessageRequest(request, MessageAudience.MEMBERS, null, "t", "b"));

    assertEquals(1, sent.recipients());
    verify(repository).insertMessage(any(), eq(request), eq(MessageAudience.MEMBERS), isNull(), eq("t"), eq("b"),
        eq(1), eq(actor), any());
  }
}
