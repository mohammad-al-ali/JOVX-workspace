package com.jovx.api.partners.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.api.PartnerListingChanged;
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

/** Administration gives a partner a tier until a date, or makes it regular (owner decisions 2026-12-01). */
class PartnerTierServiceTest {
  private static final Instant NOW = Instant.parse("2026-12-01T09:00:00Z"); // 12:00 in Damascus
  private static final LocalDate TODAY = LocalDate.of(2026, 12, 1);
  private final PartnerRepository repository = mock(PartnerRepository.class);
  private final AdministrationAccess admin = mock(AdministrationAccess.class);
  private final ApplicationEventPublisher events = mock(ApplicationEventPublisher.class);
  private final PartnerManagementService service = new PartnerManagementService(repository,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), admin, mock(ActorAccess.class),
      mock(AccountDirectory.class), mock(PartnerAccountProvisioning.class), Clock.fixed(NOW, ZoneOffset.UTC), events,
      mock(com.jovx.api.common.storage.ImageStore.class));
  private final UUID actor = UUID.randomUUID(), session = UUID.randomUUID(), partner = UUID.randomUUID();

  private Owner owner(String status, String tier, LocalDate until, Instant since) {
    var owner = new Owner(partner, UUID.randomUUID(), status, BigDecimal.TEN, tier, until, since, null);
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner));
    return owner;
  }

  @Test
  void aGoldTierIsStoredWithItsStartRecordedAnnouncedAndAudited() {
    owner("ACTIVE", null, null, null);
    service.tier(actor, session, partner, "GOLD", LocalDate.of(2027, 1, 31));

    var order = inOrder(admin, repository, events);
    order.verify(admin).require(actor, session, "partner.tier.manage");
    order.verify(repository).lockOwner(partner);
    order.verify(repository).setTier(partner, "GOLD", LocalDate.of(2027, 1, 31), NOW);
    order.verify(repository).insertTierChange(partner, "GOLD", LocalDate.of(2027, 1, 31), null, null, actor, NOW);
    order.verify(events).publishEvent(any(PartnerListingChanged.class));
    order.verify(repository).audit(partner, actor, "TIER_CHANGED", NOW);
  }

  @Test
  void extendingTheSameTierKeepsItsStartSoTheRotationPlaceDoesNotMove() {
    var since = Instant.parse("2026-10-01T00:00:00Z");
    owner("ACTIVE", "GOLD", LocalDate.of(2026, 12, 20), since);
    service.tier(actor, session, partner, "GOLD", LocalDate.of(2027, 6, 30));
    verify(repository).setTier(partner, "GOLD", LocalDate.of(2027, 6, 30), since);
  }

  @Test
  void anotherTierOrAnExpiredOneStartsNow() {
    owner("ACTIVE", "GOLD", LocalDate.of(2026, 12, 20), Instant.parse("2026-10-01T00:00:00Z"));
    service.tier(actor, session, partner, "SILVER", LocalDate.of(2027, 1, 1));
    verify(repository).setTier(partner, "SILVER", LocalDate.of(2027, 1, 1), NOW);

    var expired = new PartnerTierServiceTest();
    expired.owner("ACTIVE", "GOLD", LocalDate.of(2026, 11, 30), Instant.parse("2026-10-01T00:00:00Z"));
    expired.service.tier(expired.actor, expired.session, expired.partner, "GOLD", LocalDate.of(2027, 1, 1));
    verify(expired.repository).setTier(expired.partner, "GOLD", LocalDate.of(2027, 1, 1), NOW);
  }

  @Test
  void theLastDayMayBeToday() {
    owner("ACTIVE", null, null, null);
    service.tier(actor, session, partner, "BRONZE", TODAY);
    verify(repository).setTier(partner, "BRONZE", TODAY, NOW);
  }

  @Test
  void regularClearsTheTierAtOnceAndIsRecorded() {
    owner("ACTIVE", "GOLD", LocalDate.of(2027, 1, 31), Instant.parse("2026-10-01T00:00:00Z"));
    service.tier(actor, session, partner, "REGULAR", null);
    verify(repository).setTier(partner, null, null, null);
    verify(repository).insertTierChange(partner, null, null, "GOLD", LocalDate.of(2027, 1, 31), actor, NOW);
    verify(events).publishEvent(any(PartnerListingChanged.class));
    verify(repository).audit(partner, actor, "TIER_CHANGED", NOW);
  }

  private void refused(String code, Kind kind, String tier, LocalDate until) {
    var failure = assertThrows(DomainException.class, () -> service.tier(actor, session, partner, tier, until));
    assertEquals(code, failure.code());
    assertEquals(kind, failure.kind());
    verify(repository, never()).setTier(any(), any(), any(), any());
    verify(repository, never()).insertTierChange(any(), any(), any(), any(), any(), any(), any());
    verifyNoInteractions(events);
    verify(repository, never()).audit(any(), any(), any(), any());
  }

  @Test
  void aTierWithoutADatePastDateOrBeyondFiveYearsIsRefused() {
    owner("ACTIVE", null, null, null);
    refused("INVALID_TIER_EXPIRY", Kind.INVALID, "GOLD", null);
    refused("INVALID_TIER_EXPIRY", Kind.INVALID, "GOLD", TODAY.minusDays(1));
    refused("INVALID_TIER_EXPIRY", Kind.INVALID, "SILVER", TODAY.plusYears(5).plusDays(1));
  }

  @Test
  void regularWithADateIsRefused() {
    owner("ACTIVE", "GOLD", LocalDate.of(2027, 1, 31), Instant.parse("2026-10-01T00:00:00Z"));
    refused("INVALID_TIER_EXPIRY", Kind.INVALID, "REGULAR", LocalDate.of(2027, 1, 31));
  }

  @Test
  void anUnknownTierNameIsRefused() {
    owner("ACTIVE", null, null, null);
    refused("INVALID_TIER", Kind.INVALID, "PLATINUM", TODAY.plusDays(3));
  }

  @Test
  void aTerminatedPartnerCannotBeGivenATier() {
    owner("TERMINATED", null, null, null);
    refused("PARTNER_TERMINATED", Kind.CONFLICT, "GOLD", TODAY.plusDays(3));
  }

  @Test
  void anUnknownPartnerIsNotFound() {
    when(repository.lockOwner(partner)).thenReturn(Optional.empty());
    refused("PARTNER_NOT_FOUND", Kind.NOT_FOUND, "GOLD", TODAY.plusDays(3));
  }

  @Test
  void withoutThePermissionNothingIsReadOrWritten() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(admin).require(actor, session, "partner.tier.manage");
    var failure = assertThrows(DomainException.class, () -> service.tier(actor, session, partner, "GOLD", TODAY));
    assertEquals(Kind.FORBIDDEN, failure.kind());
    verifyNoInteractions(repository, events);
  }

  @Test
  void aPendingOrSuspendedPartnerMayBeGivenATierInAdvance() {
    owner("PENDING", null, null, null);
    service.tier(actor, session, partner, "GOLD", TODAY.plusDays(10));
    verify(repository).setTier(eq(partner), eq("GOLD"), any(), eq(NOW));
  }

  @Test
  void theHistoryRecordsWhatWasInForceBeforeTheChange() {
    owner("ACTIVE", "GOLD", LocalDate.of(2026, 12, 20), Instant.parse("2026-10-01T00:00:00Z"));
    service.tier(actor, session, partner, "SILVER", LocalDate.of(2027, 1, 1));
    verify(repository).insertTierChange(partner, "SILVER", LocalDate.of(2027, 1, 1), "GOLD", LocalDate.of(2026, 12, 20), actor, NOW);
  }

  @Test
  void anExpiredTierIsRecordedAsRegularBefore() {
    owner("ACTIVE", "GOLD", LocalDate.of(2026, 11, 30), Instant.parse("2026-10-01T00:00:00Z"));
    service.tier(actor, session, partner, "BRONZE", LocalDate.of(2027, 1, 1));
    verify(repository).insertTierChange(partner, "BRONZE", LocalDate.of(2027, 1, 1), null, null, actor, NOW);
  }

  private void changesNothing(String tier, LocalDate until) {
    service.tier(actor, session, partner, tier, until);
    verify(repository, never()).setTier(any(), any(), any(), any());
    verify(repository, never()).insertTierChange(any(), any(), any(), any(), any(), any(), any());
    verify(repository, never()).audit(any(), any(), any(), any());
    verifyNoInteractions(events);
  }

  @Test
  void repeatingTheSameTierAndDateWritesNothingAtAll() {
    owner("ACTIVE", "GOLD", LocalDate.of(2027, 1, 31), Instant.parse("2026-10-01T00:00:00Z"));
    changesNothing("GOLD", LocalDate.of(2027, 1, 31));
  }

  @Test
  void makingARegularPartnerRegularAgainWritesNothing() {
    owner("ACTIVE", null, null, null);
    changesNothing("REGULAR", null);
  }

  @Test
  void anExpiredTierMadeRegularWritesNothingEither() {
    owner("ACTIVE", "GOLD", LocalDate.of(2026, 11, 30), Instant.parse("2026-10-01T00:00:00Z"));
    changesNothing("REGULAR", null);
  }

  @Test
  void aNewExpiryOfTheSameTierIsAChange() {
    owner("ACTIVE", "GOLD", LocalDate.of(2027, 1, 31), Instant.parse("2026-10-01T00:00:00Z"));
    service.tier(actor, session, partner, "GOLD", LocalDate.of(2027, 2, 28));
    verify(repository).setTier(partner, "GOLD", LocalDate.of(2027, 2, 28), Instant.parse("2026-10-01T00:00:00Z"));
    verify(repository).insertTierChange(partner, "GOLD", LocalDate.of(2027, 2, 28), "GOLD", LocalDate.of(2027, 1, 31), actor, NOW);
  }
}
