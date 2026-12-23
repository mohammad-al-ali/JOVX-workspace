package com.jovx.api.partners.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.dto.PartnerDtos.PartnerContactPhoneRequest;
import com.jovx.api.partners.dto.PartnerDtos.RegisterPartnerRequest;
import com.jovx.api.partners.model.PartnerModels.Owner;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.partners.repository.ReferenceDefaultsRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.security.api.PartnerAccountProvisioning;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The partner's own contact phone, the WhatsApp number (owner decision 2026-12-16): who may write it, that it is
 * stored as E.164, that clearing is allowed, and that nothing else is touched.
 */
class PartnerContactPhoneServiceTest {
  private static final Instant NOW = Instant.parse("2026-12-16T09:00:00Z");
  private final PartnerRepository repository = mock(PartnerRepository.class);
  private final AdministrationAccess admin = mock(AdministrationAccess.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final PartnerAccountProvisioning accounts = mock(PartnerAccountProvisioning.class);
  private final ApplicationEventPublisher events = mock(ApplicationEventPublisher.class);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final PartnerManagementService service = new PartnerManagementService(repository, tx, admin, actors,
      mock(AccountDirectory.class), accounts, clock, events, mock(com.jovx.api.common.storage.ImageStore.class));
  private final PartnerService registration =
      new PartnerService(repository, mock(ReferenceDefaultsRepository.class), tx, accounts, admin, clock, events);
  private final UUID actor = UUID.randomUUID(), session = UUID.randomUUID(), partner = UUID.randomUUID();

  private Owner owner(UUID id, String phone) {
    return new Owner(id, UUID.randomUUID(), "ACTIVE", BigDecimal.TEN, null, null, null, phone);
  }

  private static PartnerContactPhoneRequest typed(String phone) {
    return new PartnerContactPhoneRequest(phone);
  }

  private static String code(Runnable call) {
    return assertThrows(RuntimeException.class, call::run) instanceof DomainException d ? d.code() : "OTHER";
  }

  // ---- administration ----

  @Test
  void administrationStoresTheNumberAsE164AndAuditsIt() {
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner(partner, null)));
    var answer = service.adminContactPhone(actor, session, partner, typed("0944 123 456"));
    assertEquals("+963944123456", answer.partnerContactPhone());
    var order = inOrder(admin, repository);
    order.verify(admin).require(actor, session, "partner.create");
    order.verify(repository).lockOwner(partner);
    order.verify(repository).setContactPhone(partner, "+963944123456");
    order.verify(repository).audit(eq(partner), eq(actor), eq("CONTACT_PHONE_CHANGED"), eq(NOW));
    verifyNoInteractions(events);
  }

  @Test
  void administrationCanChangeAndClearIt() {
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner(partner, "+963944123456")));
    assertEquals("+201001234567", service.adminContactPhone(actor, session, partner, typed("+20 100 123 4567")).partnerContactPhone());
    verify(repository).setContactPhone(partner, "+201001234567");
    for (String cleared : Arrays.asList(null, "", "   "))
      assertNull(service.adminContactPhone(actor, session, partner, typed(cleared)).partnerContactPhone());
    verify(repository, times(3)).setContactPhone(partner, null);
  }

  @Test
  void anInvalidNumberChangesNothing() {
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner(partner, null)));
    for (String bad : List.of("abc", "123", "+963 12", "2025550101"))
      assertThrows(IllegalArgumentException.class, () -> service.adminContactPhone(actor, session, partner, typed(bad)), bad);
    verify(repository, never()).setContactPhone(any(), any());
    verify(repository, never()).audit(any(), any(), any(), any());
  }

  @Test
  void withoutThePermissionNothingIsRead() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(admin).require(actor, session, "partner.create");
    assertEquals("FORBIDDEN", code(() -> service.adminContactPhone(actor, session, partner, typed("0944123456"))));
    verifyNoInteractions(repository);
  }

  @Test
  void anUnknownPartnerIsNotFound() {
    when(repository.lockOwner(partner)).thenReturn(Optional.empty());
    assertEquals("PARTNER_NOT_FOUND", code(() -> service.adminContactPhone(actor, session, partner, typed("0944123456"))));
    verify(repository, never()).setContactPhone(any(), any());
  }

  // ---- the partner itself ----

  @Test
  void theOwnerChangesItsOwnPartnersNumberOnly() {
    var mine = owner(partner, null);
    when(repository.activeOwner(actor, true)).thenReturn(Optional.of(mine));
    assertEquals("+963944123456", service.ownSetContactPhone(actor, session, typed("0944123456")).partnerContactPhone());
    verify(actors).requireRole(actor, session, "PARTNER");
    verify(repository).setContactPhone(partner, "+963944123456");
    // The partner is found by the signed-in account; no other partner's id is ever written.
    verify(repository, never()).setContactPhone(argThat(id -> !partner.equals(id)), any());
    verify(repository, never()).lockOwner(any());
    verify(repository, never()).findOwner(any());
  }

  @Test
  void anotherPartnerCannotEditIt() {
    // The caller is not a PARTNER account (an employee, a member, another role): refused before the partner is read.
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(actors).requireRole(actor, session, "PARTNER");
    assertEquals("FORBIDDEN", code(() -> service.ownSetContactPhone(actor, session, typed("0944123456"))));
    assertEquals("FORBIDDEN", code(() -> service.ownContactPhone(actor, session)));
    verifyNoInteractions(repository);
    // A partner account whose partner is not active owns nothing to edit.
    reset(actors);
    when(repository.activeOwner(actor, true)).thenReturn(Optional.empty());
    assertEquals("FORBIDDEN", code(() -> service.ownSetContactPhone(actor, session, typed("0944123456"))));
    verify(repository, never()).setContactPhone(any(), any());
  }

  @Test
  void theOwnerReadsAndClearsItsNumber() {
    when(repository.activeOwner(actor, false)).thenReturn(Optional.of(owner(partner, "+963944123456")));
    assertEquals("+963944123456", service.ownContactPhone(actor, session).partnerContactPhone());
    when(repository.activeOwner(actor, true)).thenReturn(Optional.of(owner(partner, "+963944123456")));
    assertNull(service.ownSetContactPhone(actor, session, typed("")).partnerContactPhone());
    verify(repository).setContactPhone(partner, null);
  }

  @Test
  void theSameNumberAgainWritesAndAuditsNothing() {
    when(repository.activeOwner(actor, true)).thenReturn(Optional.of(owner(partner, "+963944123456")));
    assertEquals("+963944123456", service.ownSetContactPhone(actor, session, typed("00963 944 123 456")).partnerContactPhone());
    verify(repository, never()).setContactPhone(any(), any());
    verify(repository, never()).audit(any(), any(), any(), any());
  }

  // ---- registration ----

  private RegisterPartnerRequest registerWith(String partnerPhone) {
    return new RegisterPartnerRequest("علي", "متجر", UUID.randomUUID(), "0955111222", "048291", BigDecimal.TEN,
        UUID.randomUUID(), UUID.randomUUID(), null, "011 222 3333", partnerPhone);
  }

  private void registrationAllowed() {
    when(repository.categoryChoosable(any())).thenReturn(true);
    when(repository.addressBelongsToCity(any(), any())).thenReturn(true);
    when(accounts.createPending(any(), any(), any())).thenReturn(UUID.randomUUID());
  }

  @Test
  void registrationStoresThePartnersNumberAsE164AndLeavesTheStorePhoneAlone() {
    registrationAllowed();
    registration.create(actor, session, registerWith("0944123456"));
    verify(repository).insertOwner(any(), any(), eq(BigDecimal.TEN), eq("+963944123456"));
    // The first store keeps the phone it was given, as typed: it is the store's phone for calls.
    verify(repository).insertStore(any(), any(), argThat(s -> "011 222 3333".equals(s.contactPhone())), eq("PENDING"), any());
  }

  @Test
  void registrationWithoutANumberStoresNullAndAnInvalidOneCreatesNothing() {
    registrationAllowed();
    for (String none : Arrays.asList(null, "", "  ")) registration.create(actor, session, registerWith(none));
    verify(repository, times(3)).insertOwner(any(), any(), any(), isNull());
    clearInvocations(repository, accounts);
    registrationAllowed();
    assertThrows(IllegalArgumentException.class, () -> registration.create(actor, session, registerWith("not a number")));
    verify(accounts, never()).createPending(any(), any(), any());
    verify(repository, never()).insertOwner(any(), any(), any(), any());
  }
}
