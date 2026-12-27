package com.jovx.api.ads.service;

import com.jovx.api.ads.model.PointsBannerModels.Audience;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.ads.dto.AdDtos.AdEventRequest;
import com.jovx.api.ads.model.AdModels.*;
import com.jovx.api.ads.repository.AdsRepository;
import com.jovx.api.catalog.api.ProductDirectory;
import com.jovx.api.catalog.api.ProductDirectory.ProductRef;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.security.api.ActionLimits;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.function.Executable;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class PublicAdsServiceTest {
  /** 13:00 in Damascus (UTC+3): Damascus day 2026-12-04. */
  static final Instant NOW = Instant.parse("2026-12-04T10:00:00Z");
  final AdsRepository repository = mock(AdsRepository.class);
  final PartnerLookup partners = mock(PartnerLookup.class);
  final ProductDirectory products = mock(ProductDirectory.class);
  final ImageStore images = mock(ImageStore.class);
  final ActionLimits limits = mock(ActionLimits.class);
  final PublicAdsService service = new PublicAdsService(repository, partners, products, images, limits,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  final UUID partner = UUID.randomUUID(), store = UUID.randomUUID(), product = UUID.randomUUID();

  static Campaign campaign(int n, int priority, DestinationType type, UUID destination) {
    return new Campaign(new UUID(0, n), UUID.randomUUID(), "عرض " + n, n % 2 == 0 ? "تفاصيل" : null, "ads/" + n + ".jpg",
        type, destination, NOW.minusSeconds(3600 + n), NOW.plusSeconds(3600), priority, CampaignStatus.ACTIVE,
        Set.of(Placement.HOME_TOP), UUID.randomUUID(), NOW, NOW);
  }

  static void fails(Kind kind, String code, Executable call) {
    var e = assertThrows(DomainException.class, call);
    assertEquals(kind, e.kind());
    assertEquals(code, e.code());
  }

  @BeforeEach
  void storage() {
    when(images.publicUrl(any())).thenAnswer(i -> "https://cdn.test/" + i.getArgument(0));
  }

  @Test
  void anUnknownOrMissingPlaceIsRefusedBeforeAnyRead() {
    for (String bad : Arrays.asList(null, "", "CITY_TOP", "home_top"))
      fails(Kind.INVALID, "INVALID_PLACEMENT", () -> service.ads(bad));
    verifyNoInteractions(repository);
  }

  @Test
  void aPlaceThatIsOffOrEmptyAnswersNoItems() {
    when(repository.inForce(Placement.STORE_TOP, NOW)).thenReturn(List.of());
    assertEquals(List.of(), service.ads("STORE_TOP").items());
  }

  @Test
  void thePointsPlaceIsNotPublicAndFollowsItsAudience() {
    when(repository.inForce(Placement.POINTS_TOP, NOW))
        .thenReturn(List.of(campaign(1, 5, DestinationType.NONE, null)));
    assertEquals(List.of(), service.ads("POINTS_TOP").items());
    // Nothing chosen (or everyone): card holders and family members both see it.
    assertEquals(1, service.pointsAds(false).items().size());
    assertEquals(1, service.pointsAds(true).items().size());
    when(repository.audience(Placement.POINTS_TOP)).thenReturn(Optional.of(Audience.HOLDER));
    assertEquals(1, service.pointsAds(false).items().size());
    assertEquals(List.of(), service.pointsAds(true).items());
    when(repository.audience(Placement.POINTS_TOP)).thenReturn(Optional.of(Audience.FAMILY));
    assertEquals(List.of(), service.pointsAds(false).items());
    assertEquals("POINTS_TOP", service.pointsAds(true).items().getFirst().placement());
  }

  @Test
  void itemsArePriorityOrderedCappedAtFiveAndCarryTheirDestinations() {
    var list = new ArrayList<Campaign>();
    for (int i = 1; i <= 6; i++) list.add(campaign(i, 10, DestinationType.NONE, null));
    var first = campaign(7, 99, DestinationType.PARTNER, partner);
    var second = campaign(8, 50, DestinationType.PRODUCT, product);
    list.add(second);
    list.add(first);
    when(repository.inForce(Placement.HOME_TOP, NOW)).thenReturn(list);
    when(partners.listedStores()).thenReturn(List.of(
        new ListedStore(UUID.randomUUID(), partner, "ي فرع", UUID.randomUUID(), "دمشق", BigDecimal.TEN, PartnerTier.REGULAR),
        new ListedStore(store, partner, "أ فرع", UUID.randomUUID(), "دمشق", BigDecimal.TEN, PartnerTier.REGULAR)));
    var productStore = UUID.randomUUID();
    when(products.product(product)).thenReturn(Optional.of(new ProductRef(product, productStore, true)));

    var items = service.ads("HOME_TOP").items();
    assertEquals(5, items.size());
    assertEquals(first.id(), items.get(0).id());
    assertEquals("PARTNER", items.get(0).destinationType());
    assertEquals(store, items.get(0).destinationId(), "the partner's first store by name, never the partner id");
    assertEquals(store, items.get(0).storeId());
    assertEquals(second.id(), items.get(1).id());
    assertEquals(product, items.get(1).destinationId());
    assertEquals(productStore, items.get(1).storeId());
    assertEquals("NONE", items.get(2).destinationType());
    assertNull(items.get(2).destinationId());
    assertNull(items.get(2).storeId());
    assertEquals("HOME_TOP", items.get(2).placement());
    assertEquals("https://cdn.test/" + first.imageKey(), items.get(0).imageUrl());
  }

  @Test
  void anAdWhoseDestinationIsNoLongerShownIsLeftOut() {
    var hiddenProduct = campaign(1, 50, DestinationType.PRODUCT, product);
    var unlistedPartner = campaign(2, 50, DestinationType.PARTNER, partner);
    var deleted = campaign(3, 50, DestinationType.PRODUCT, UUID.randomUUID());
    var plain = campaign(4, 1, DestinationType.NONE, null);
    when(repository.inForce(Placement.PARTNERS_LIST, NOW)).thenReturn(List.of(hiddenProduct, unlistedPartner, deleted, plain));
    when(products.product(product)).thenReturn(Optional.of(new ProductRef(product, store, false)));
    when(partners.listedStores()).thenReturn(List.of());
    var items = service.ads("PARTNERS_LIST").items();
    assertEquals(List.of(plain.id()), items.stream().map(i -> i.id()).toList());
  }

  @Test
  void rowsTheRuleDoesNotHoldInForceAreDroppedEvenIfReturned() {
    var paused = new Campaign(new UUID(0, 9), UUID.randomUUID(), "x", null, "k", DestinationType.NONE, null,
        NOW.minusSeconds(5), NOW.plusSeconds(5), 5, CampaignStatus.PAUSED, Set.of(Placement.HOME_TOP), UUID.randomUUID(),
        NOW, NOW);
    when(repository.inForce(Placement.HOME_TOP, NOW)).thenReturn(List.of(paused));
    assertEquals(List.of(), service.ads("HOME_TOP").items());
  }

  // ---- events ----

  AdEventRequest event(UUID id, Campaign c, String placement, String type) {
    return new AdEventRequest(id, c.id(), placement, type);
  }

  @Test
  void aViewOfACampaignInForceIsCountedOnTheDamascusDayAndARetryIsNot() {
    var c = campaign(1, 5, DestinationType.NONE, null);
    when(repository.inForce(Placement.HOME_TOP, NOW)).thenReturn(List.of(c));
    var id = UUID.randomUUID();
    when(repository.recordReceipt(id, NOW)).thenReturn(true, false);
    service.record(event(id, c, "HOME_TOP", "VIEW"));
    service.record(event(id, c, "HOME_TOP", "VIEW"));
    verify(repository, times(1)).count(c.id(), Placement.HOME_TOP, LocalDate.of(2026, 12, 4), EventType.VIEW);
    verify(limits, times(1)).reserve(eq("ad-event:" + c.id() + ":HOME_TOP:VIEW"), eq(600), eq(Duration.ofMinutes(1)));
  }

  @Test
  void aCampaignNotInForceInThatPlaceIsNotCounted() {
    var c = campaign(1, 5, DestinationType.NONE, null);
    when(repository.inForce(Placement.HOME_TOP, NOW)).thenReturn(List.of(c));
    when(repository.inForce(Placement.STORE_TOP, NOW)).thenReturn(List.of());
    fails(Kind.NOT_FOUND, "AD_NOT_IN_FORCE", () -> service.record(event(UUID.randomUUID(), c, "STORE_TOP", "CLICK")));
    var other = campaign(2, 5, DestinationType.NONE, null);
    fails(Kind.NOT_FOUND, "AD_NOT_IN_FORCE", () -> service.record(event(UUID.randomUUID(), other, "HOME_TOP", "CLICK")));
    verify(repository, never()).recordReceipt(any(), any());
    verify(repository, never()).count(any(), any(), any(), any());
  }

  @Test
  void badPlaceOrTypeAreRefused() {
    var c = campaign(1, 5, DestinationType.NONE, null);
    fails(Kind.INVALID, "INVALID_PLACEMENT", () -> service.record(event(UUID.randomUUID(), c, "NOWHERE", "VIEW")));
    fails(Kind.INVALID, "INVALID_AD_EVENT", () -> service.record(event(UUID.randomUUID(), c, "HOME_TOP", "IMPRESSION")));
    verifyNoInteractions(repository);
  }

  @Test
  void overTheCeilingTheEventIsRefusedWithRetryAfterAndNotCounted() {
    var c = campaign(1, 5, DestinationType.NONE, null);
    when(repository.inForce(Placement.HOME_TOP, NOW)).thenReturn(List.of(c));
    when(repository.recordReceipt(any(), any())).thenReturn(true);
    when(limits.reserve(any(), anyInt(), any())).thenReturn(42L);
    var e = assertThrows(DomainException.class, () -> service.record(event(UUID.randomUUID(), c, "HOME_TOP", "CLICK")));
    assertEquals(Kind.RATE_LIMITED, e.kind());
    assertEquals("AD_EVENTS_RATE_LIMITED", e.code());
    assertEquals(42L, e.retryAfterSeconds());
    verify(repository, never()).count(any(), any(), any(), any());
  }
}
