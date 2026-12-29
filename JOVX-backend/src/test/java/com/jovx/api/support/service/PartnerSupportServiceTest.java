package com.jovx.api.support.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.api.SupportReplyReads;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.support.dto.SupportDtos.*;
import com.jovx.api.support.model.SupportModels.*;
import com.jovx.api.support.repository.SupportRepository;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** What differs from a member's tickets; the shared rules are covered by {@link MemberSupportServiceTest}. */
class PartnerSupportServiceTest {
  private static final Instant NOW = Instant.parse("2026-12-29T09:00:00Z");
  private final SupportRepository repository = mock(SupportRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final AdminNotifier admins = mock(AdminNotifier.class);
  private final PartnerSupportService service = new PartnerSupportService(repository, actors, partners,
      mock(SupportReplyReads.class), admins, new TransactionTemplate(mock(PlatformTransactionManager.class)),
      Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID owner = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();

  @Test
  void anOwnerOpensATicketAsAPartnerAndSupportHearsOfIt() {
    when(partners.ownedBy(owner)).thenReturn(Optional.of(
        new PartnerRef(UUID.randomUUID(), "SUSPENDED", "Shop", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    var posted = service.create(owner, session, new CreateTicketRequest(UUID.randomUUID(), "Wallet", "Hello"));
    verify(actors).requireRole(owner, session, "PARTNER");
    verify(repository).insert(argThat((Ticket t) -> t.member().equals(owner) && t.status() == Status.WAITING_SUPPORT));
    verify(admins).toHolders(eq("support.manage"), isNull(), eq(Notifier.ADMIN_SUPPORT_MESSAGE), any(), eq("Wallet"),
        eq(Map.of("ticketId", posted.ticket().id().toString())), eq(NOW));
  }

  @Test
  void anAccountWithoutAPartnerWritesNothing() {
    var refused = assertThrows(DomainException.class,
        () -> service.create(owner, session, new CreateTicketRequest(UUID.randomUUID(), "Wallet", "Hello")));
    assertEquals("PARTNER_NOT_FOUND", refused.code());
    verify(repository, never()).insert(any(Ticket.class));
  }

  @Test
  void anotherAccountsTicketDoesNotExist() {
    var other = Ticket.opened(UUID.randomUUID(), UUID.randomUUID(), "Card", NOW);
    when(repository.ticket(other.id())).thenReturn(Optional.of(other));
    assertEquals("SUPPORT_TICKET_NOT_FOUND",
        assertThrows(DomainException.class, () -> service.ticket(owner, session, other.id(), null, 50)).code());
  }
}
