package com.jovx.api.ratings.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.ratings.dto.RatingDtos.StarCount;
import com.jovx.api.ratings.model.RatingModels.*;
import com.jovx.api.ratings.repository.RatingRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AccountDirectory.AccountSummary;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class RatingReadServiceTest {
  private static final Instant AT = Instant.parse("2026-12-04T09:00:00Z");
  private final RatingRepository repository = mock(RatingRepository.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final AccountDirectory directory = mock(AccountDirectory.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final RatingReadService service = new RatingReadService(repository, partners, directory, actors,
      new TransactionTemplate(mock(PlatformTransactionManager.class)));
  private final UUID partner = UUID.randomUUID();
  private final UUID rater = UUID.randomUUID();

  private void partner(String status) {
    when(partners.byId(partner)).thenReturn(Optional.of(
        new PartnerRef(partner, status, "مطعم", BigDecimal.TEN, PartnerTier.REGULAR, null)));
  }

  private static String code(org.junit.jupiter.api.function.Executable call) {
    return assertThrows(DomainException.class, call).code();
  }

  @Test
  void thePublicPageHasTheSummaryAllFiveStarsAndTheRatersNames() {
    partner("ACTIVE");
    when(repository.summary(partner)).thenReturn(new Summary(Map.of(5, 1, 2, 1)));
    var rating = new Rating(UUID.randomUUID(), partner, rater, 2, UUID.randomUUID(), Status.VISIBLE, null, null, null,
        AT, AT);
    when(repository.visible(partner, 20, 0)).thenReturn(List.of(new Listed(rating, "النظافة")));
    when(directory.summaries(any())).thenReturn(Map.of(rater, new AccountSummary(rater, "سارة أحمد", null, "ACTIVE", AT)));

    var page = service.publicRatings(partner, null, null);

    assertEquals(new BigDecimal("3.5"), page.average());
    assertEquals(2, page.count());
    assertEquals(List.of(new StarCount(1, 0), new StarCount(2, 1), new StarCount(3, 0), new StarCount(4, 0),
        new StarCount(5, 1)), page.distribution());
    assertEquals("سارة أحمد", page.items().getFirst().memberName());
    assertEquals("النظافة", page.items().getFirst().reasonLabel());
    verifyNoInteractions(actors);
  }

  @Test
  void withoutRatingsTheAverageIsNullAndTheDistributionStillHasFiveZeros() {
    partner("ACTIVE");
    when(repository.summary(partner)).thenReturn(new Summary(Map.of()));
    var page = service.publicRatings(partner, 0, 50);
    assertNull(page.average());
    assertEquals(0, page.count());
    assertEquals(5, page.distribution().size());
    assertTrue(page.distribution().stream().allMatch(s -> s.count() == 0));
    verify(directory, never()).summaries(any());
  }

  @Test
  void anUnknownOrInactivePartnerIsNotFoundAndBadPagesAreInvalid() {
    when(partners.byId(partner)).thenReturn(Optional.empty());
    assertEquals("PARTNER_NOT_FOUND", code(() -> service.publicRatings(partner, null, null)));
    partner("SUSPENDED");
    assertEquals("PARTNER_NOT_FOUND", code(() -> service.publicRatings(partner, null, null)));
    for (var bad : List.of(new Integer[] {-1, null}, new Integer[] {10_001, null}, new Integer[] {null, 0},
        new Integer[] {null, 51}))
      assertEquals("INVALID_QUERY", code(() -> service.publicRatings(partner, bad[0], bad[1])));
    verify(repository, never()).visible(any(), anyInt(), anyInt());
  }

  @Test
  void thePartnerReadsItsOwnRatings() {
    var owner = UUID.randomUUID();
    var session = UUID.randomUUID();
    when(partners.ownedBy(owner)).thenReturn(Optional.of(
        new PartnerRef(partner, "SUSPENDED", "مطعم", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(repository.summary(partner)).thenReturn(new Summary(Map.of(4, 3)));

    var page = service.partnerRatings(owner, session, "PARTNER", null, 10);

    verify(actors).requireRole(owner, session, "PARTNER");
    assertEquals(partner, page.partnerId());
    assertEquals(new BigDecimal("4.0"), page.average());
    when(partners.ownedBy(owner)).thenReturn(Optional.empty());
    assertEquals("PARTNER_NOT_FOUND", code(() -> service.partnerRatings(owner, session, "PARTNER", null, null)));
  }

  @Test
  void anEmployeeWithTheGrantReadsItsPartnersRatings() {
    var employee = UUID.randomUUID();
    var session = UUID.randomUUID();
    when(partners.employerOf(employee)).thenReturn(Optional.of(
        new PartnerRef(partner, "ACTIVE", "مطعم", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(repository.summary(partner)).thenReturn(new Summary(Map.of(4, 3)));

    var page = service.partnerRatings(employee, session, "PARTNER_EMPLOYEE", null, 10);

    verify(actors).requireRole(employee, session, "PARTNER_EMPLOYEE");
    verify(actors).requirePermission(employee, session, "partner.ratings.view");
    verify(partners, never()).ownedBy(any());
    assertEquals(partner, page.partnerId());
    assertEquals(new BigDecimal("4.0"), page.average());
  }

  @Test
  void anEmployeeWithoutTheGrantReadsNothing() {
    var employee = UUID.randomUUID();
    var session = UUID.randomUUID();
    doThrow(new DomainException(DomainException.Kind.FORBIDDEN, "FORBIDDEN")).when(actors)
        .requirePermission(employee, session, "partner.ratings.view");

    assertEquals("FORBIDDEN", code(() -> service.partnerRatings(employee, session, "PARTNER_EMPLOYEE", null, null)));
    verify(repository, never()).summary(any());
    verify(repository, never()).visible(any(), anyInt(), anyInt());
  }

  @Test
  void anEmployeeWithoutAnEmployerIsForbidden() {
    var employee = UUID.randomUUID();
    when(partners.employerOf(employee)).thenReturn(Optional.empty());
    assertEquals("FORBIDDEN", code(() -> service.partnerRatings(employee, UUID.randomUUID(), "PARTNER_EMPLOYEE", null, null)));
  }
}
