package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.dto.CatalogDtos.QuoteRequest;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** The product form's preview runs the pricing checks of create and update and stores nothing. */
class CatalogQuoteTest {
  private final CatalogRepository repository = mock(CatalogRepository.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final CatalogService service = new CatalogService(repository, partners, actors, mock(ImageStore.class),
      mock(ImageProcessor.class), new TransactionTemplate(mock(PlatformTransactionManager.class)),
      Clock.fixed(Instant.parse("2026-12-21T10:00:00Z"), ZoneOffset.UTC), mock(TopDiscountCache.class));
  private final UUID actor = UUID.randomUUID(), session = UUID.randomUUID();

  private void partnerWithMinimum(String percent) {
    partner(percent, PartnerTier.REGULAR);
  }

  private void partner(String percent, PartnerTier tier) {
    var partner = new PartnerRef(UUID.randomUUID(), "ACTIVE", "متجر", new BigDecimal(percent), tier, null);
    when(partners.ownedBy(actor)).thenReturn(Optional.of(partner));
    when(partners.employerOf(actor)).thenReturn(Optional.of(partner));
  }

  @Test
  void anAutomaticQuoteUsesThePartnersMinimumDiscountAndTheMinimumPoints() {
    partnerWithMinimum("10");
    var quote = service.quote(actor, session, "PARTNER", new QuoteRequest(10_000L, null, null));
    assertEquals(9_000, quote.memberPriceAmount());
    assertEquals(10, quote.discountPercent());
    assertEquals(200, quote.minimumPoints());
    assertEquals(200, quote.points());
    verify(actors).requireRole(actor, session, "PARTNER");
    verifyNoInteractions(repository);
  }

  @Test
  void memberPointsAreWhatTheTierMakesTheMemberEarnWhileTheMinimumAndTheStoredPointsStay() {
    partner("10", PartnerTier.GOLD);
    var automatic = service.quote(actor, session, "PARTNER", new QuoteRequest(20_000L, null, null));
    assertEquals(400, automatic.minimumPoints());
    assertEquals(400, automatic.points());
    assertEquals(1_600, automatic.memberPoints(), "gold raises the least a member earns to 8%");
    var higher = service.quote(actor, session, "PARTNER", new QuoteRequest(20_000L, null, 2_000L));
    assertEquals(2_000, higher.memberPoints(), "the partner's own higher figure is kept");
    partner("10", PartnerTier.REGULAR);
    assertEquals(400, service.quote(actor, session, "PARTNER", new QuoteRequest(20_000L, null, null)).memberPoints());
  }

  @Test
  void aCustomPriceNotAboveTheAutomaticOneIsKeptAndTheDiscountIsRoundedDown() {
    partnerWithMinimum("10");
    var quote = service.quote(actor, session, "PARTNER", new QuoteRequest(10_000L, 8_210L, 900L));
    assertEquals(8_210, quote.memberPriceAmount());
    assertEquals(17, quote.discountPercent());
    assertEquals(900, quote.points());
    var edge = service.quote(actor, session, "PARTNER", new QuoteRequest(10_000L, 9_000L, null));
    assertEquals(9_000, edge.memberPriceAmount(), "exactly the automatic price is allowed");
  }

  @Test
  void theRefusalsAreThoseOfSavingAProduct() {
    partnerWithMinimum("10");
    assertEquals("MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT", assertThrows(DomainException.class,
        () -> service.quote(actor, session, "PARTNER", new QuoteRequest(10_000L, 9_001L, null))).code());
    assertEquals("POINTS_BELOW_MINIMUM", assertThrows(DomainException.class,
        () -> service.quote(actor, session, "PARTNER", new QuoteRequest(10_000L, null, 199L))).code());
    assertEquals("INVALID_PRICE", assertThrows(DomainException.class,
        () -> service.quote(actor, session, "PARTNER", new QuoteRequest(0L, null, null))).code());
  }

  @Test
  void anEmployeeNeedsCatalogSubmitAndAnUnknownPartnerIsForbidden() {
    partnerWithMinimum("10");
    service.quote(actor, session, "PARTNER_EMPLOYEE", new QuoteRequest(10_000L, null, null));
    verify(actors).requirePermission(actor, session, "catalog.submit");
    when(partners.ownedBy(actor)).thenReturn(Optional.empty());
    assertEquals("FORBIDDEN", assertThrows(DomainException.class,
        () -> service.quote(actor, session, "PARTNER", new QuoteRequest(10_000L, null, null))).code());
  }
}
