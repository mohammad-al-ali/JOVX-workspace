package com.jovx.api.partners.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.dto.PartnerDtos.StoreRequest;
import com.jovx.api.partners.model.PartnerModels.Owner;
import com.jovx.api.partners.repository.PartnerRepository;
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

/** One store per partner (owner decisions 2026-12-16): a second store is refused by administration and by the owner. */
class PartnerSingleStoreServiceTest {
  private final PartnerRepository repository = mock(PartnerRepository.class);
  private final AdministrationAccess admin = mock(AdministrationAccess.class);
  private final PartnerManagementService service = new PartnerManagementService(repository,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), admin, mock(ActorAccess.class),
      mock(AccountDirectory.class), mock(PartnerAccountProvisioning.class),
      Clock.fixed(Instant.parse("2026-12-16T09:00:00Z"), ZoneOffset.UTC), mock(ApplicationEventPublisher.class));
  private final UUID actor = UUID.randomUUID(), session = UUID.randomUUID(), partner = UUID.randomUUID();
  private final StoreRequest request = new StoreRequest("متجر", UUID.randomUUID(), UUID.randomUUID(),
      UUID.randomUUID(), null, null, null, null, null);

  private void owner(int stores) {
    var owner = new Owner(partner, UUID.randomUUID(), "ACTIVE", BigDecimal.TEN, null, null, null, null);
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner));
    when(repository.activeOwner(actor, true)).thenReturn(Optional.of(owner));
    when(repository.storeCount(partner)).thenReturn(stores);
  }

  @Test
  void administrationCannotAddASecondStore() {
    owner(1);
    var failure = assertThrows(DomainException.class, () -> service.adminAddStore(actor, session, partner, request));
    assertEquals(Kind.CONFLICT, failure.kind());
    assertEquals("PARTNER_STORE_EXISTS", failure.code());
    verify(repository, never()).insertStore(any(), any(), any(), any(), any());
  }

  @Test
  void theOwnerCannotAddASecondStore() {
    owner(1);
    var failure = assertThrows(DomainException.class, () -> service.ownAddStore(actor, session, request));
    assertEquals("PARTNER_STORE_EXISTS", failure.code());
    verify(repository, never()).insertStore(any(), any(), any(), any(), any());
  }

  @Test
  void theRuleIsCheckedBeforeTheRequestIsValidated() {
    owner(2);
    var bad = new StoreRequest(" ", null, null, null, null, null, null, null, null);
    assertEquals("PARTNER_STORE_EXISTS",
        assertThrows(DomainException.class, () -> service.adminAddStore(actor, session, partner, bad)).code());
  }
}
