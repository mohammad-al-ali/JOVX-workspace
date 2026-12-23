package com.jovx.api.partners.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.partners.api.StoreProductSearch;
import com.jovx.api.partners.dto.PartnerDtos.PublicStoreItem;
import com.jovx.api.partners.model.PartnerModels.DirectoryRow;
import com.jovx.api.partners.model.PartnerTiers;
import com.jovx.api.partners.repository.PartnerRepository;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;

/** The public stores list and the Home featured section: validation, tier order, explicit sorts. */
class PartnerDirectoryServiceTest {
  // 2026-12-01 09:00 UTC is midday in Damascus.
  private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-01T09:00:00Z"), ZoneOffset.UTC);
  private static final LocalDate TODAY = LocalDate.of(2026, 12, 1);
  private static final Instant SINCE = Instant.parse("2026-01-01T00:00:00Z");
  private final PartnerRepository repository = mock(PartnerRepository.class);
  private final StoreProductSearch products = mock(StoreProductSearch.class);
  private final com.jovx.api.partners.api.PartnerRatingSummaries ratings =
      mock(com.jovx.api.partners.api.PartnerRatingSummaries.class);
  private final com.jovx.api.common.storage.ImageStore images = mock(com.jovx.api.common.storage.ImageStore.class);
  private final PartnerDirectoryService service = new PartnerDirectoryService(repository, products, ratings, CLOCK, images);
  private final List<DirectoryRow> rows = new ArrayList<>();
  private int next = 1;

  PartnerDirectoryServiceTest() {
    when(repository.directoryRows(any(), any(), any(), any())).thenReturn(rows);
    when(repository.hoursOf(any())).thenReturn(Map.of());
    // The one-store read sees exactly the rows the list sees: a store not in rows is one the list hides.
    when(repository.directoryRow(any())).thenAnswer(call ->
        rows.stream().filter(r -> r.id().equals(call.getArgument(0))).findFirst());
  }

  /** A store; partner n entered the tier n days after 1 January. latitude = 33 + lat. */
  DirectoryRow store(String name, int partner, String tier, LocalDate until, String discount, double lat) {
    return add(name, partner, tier, until, discount, new BigDecimal(33 + lat));
  }

  DirectoryRow add(String name, int partner, String tier, LocalDate until, String discount, BigDecimal latitude) {
    var row = new DirectoryRow(new UUID(0, next++), new UUID(1, partner), name, new UUID(2, 1), "مطاعم",
        new BigDecimal(discount), tier, until, tier == null ? null : SINCE.plusSeconds(partner * 86_400L), null,
        new UUID(3, 1), "دمشق", "المزة", null, latitude, latitude == null ? null : new BigDecimal("36.3"), null, null);
    rows.add(row);
    return row;
  }

  List<String> names(com.jovx.api.partners.dto.PartnerDtos.PublicStorePage page) {
    return page.items().stream().map(PublicStoreItem::name).toList();
  }

  void sample() {
    store("عادي أ", 9, null, null, "30", 0.9);
    store("فضي", 2, "SILVER", TODAY, "12", 0.5);
    store("ذهبي 1", 1, "GOLD", TODAY.plusDays(40), "5", 0.4);
    store("ذهبي 2", 3, "GOLD", TODAY.plusDays(40), "7", 0.1);
    store("برونزي", 4, "BRONZE", TODAY.plusDays(1), "9", 0.3);
    store("منتهي", 5, "GOLD", TODAY.minusDays(1), "20", 0.2);
  }

  @Test
  void theDefaultOrderIsGoldSilverBronzeThenRegularAndAnExpiredTierIsRegular() {
    sample();
    var page = service.stores(null, null, null, null, null, null, null, null, null);
    assertEquals(6, page.total());
    assertEquals(TODAY, page.day());
    // Two gold partners take daily turns; the expired gold is regular, ordered by name after the other regular one.
    var tiers = page.items().stream().map(PublicStoreItem::tier).toList();
    assertEquals(List.of("GOLD", "GOLD", "SILVER", "BRONZE", "REGULAR", "REGULAR"), tiers);
    assertEquals(List.of(8, 8, 6, 4, 2, 2), page.items().stream().map(PublicStoreItem::pointsPercent).toList());
    assertEquals(List.of("عادي أ", "منتهي"), names(page).subList(4, 6));
  }

  @Test
  void theSameDayGivesTheSameOrderToEveryone() {
    sample();
    assertEquals(names(service.stores(null, null, null, null, null, null, null, null, null)),
        names(service.stores(null, null, null, null, null, null, null, null, null)));
  }

  @Test
  void anExplicitSortIsKeptWithNoTierPriority() {
    sample();
    var byDiscount = service.stores(null, null, null, null, "DISCOUNT_DESC", null, null, null, null);
    assertEquals(List.of("عادي أ", "منتهي", "فضي", "برونزي", "ذهبي 2", "ذهبي 1"), names(byDiscount));
    var byName = service.stores(null, null, null, null, "NAME", null, null, null, null);
    assertEquals(names(byName).stream().sorted().toList(), names(byName));
  }

  @Test
  void nearestOrdersByDistanceAndFillsDistanceMeters() {
    sample();
    var page = service.stores(null, null, null, null, "NEAREST", 33.0, 36.3, null, null);
    assertEquals(List.of("ذهبي 2", "منتهي", "برونزي", "ذهبي 1", "فضي", "عادي أ"), names(page));
    var distances = page.items().stream().map(PublicStoreItem::distanceMeters).toList();
    assertTrue(distances.stream().allMatch(Objects::nonNull));
    assertEquals(distances.stream().sorted().toList(), distances);
  }

  @Test
  void aStoreWithoutAMapPointComesLastWhenNearest() {
    sample();
    add("بلا موقع", 8, null, null, "10", null);
    var page = service.stores(null, null, null, null, "NEAREST", 33.0, 36.3, null, null);
    assertEquals("بلا موقع", names(page).getLast());
    assertNull(page.items().getLast().distanceMeters());
  }

  @Test
  void distanceIsGivenWithLatAndLngEvenForTheDefaultOrder() {
    sample();
    var withPoint = service.stores(null, null, null, null, null, 33.0, 36.3, null, null);
    assertTrue(withPoint.items().stream().allMatch(i -> i.distanceMeters() != null));
    var without = service.stores(null, null, null, null, null, null, null, null, null);
    assertTrue(without.items().stream().allMatch(i -> i.distanceMeters() == null));
  }

  @Test
  void theTierFilterKeepsFeaturedOrOneTier() {
    sample();
    assertEquals(4, service.stores(null, null, null, "FEATURED", null, null, null, null, null).total());
    assertEquals(List.of("فضي"), names(service.stores(null, null, null, "SILVER", null, null, null, null, null)));
    assertEquals(List.of("عادي أ", "منتهي"),
        names(service.stores(null, null, null, "REGULAR", null, null, null, null, null)));
  }

  @Test
  void aPageIsACutOfTheSameOrderAndReportsTheTotal() {
    sample();
    var all = names(service.stores(null, null, null, null, null, null, null, null, null));
    var page = service.stores(null, null, null, null, null, null, null, 2, 3);
    assertEquals(all.subList(2, 5), names(page));
    assertEquals(6, page.total());
    assertEquals(2, page.offset());
    assertEquals(3, page.limit());
    assertTrue(service.stores(null, null, null, null, null, null, null, 9_000, 50).items().isEmpty());
  }

  @Test
  void textSearchAsksTheCatalogForStoresSellingItAndKeepsTierOrder() {
    sample();
    var selling = Set.of(new UUID(0, 1));
    when(products.storesSelling("شاورما")).thenReturn(selling);
    service.stores("  شاورما ", null, null, null, null, null, null, null, null);
    verify(repository).directoryRows("شاورما", null, null, selling);
  }

  @Test
  void withoutTextTheCatalogIsNotAsked() {
    sample();
    service.stores(" ", null, null, null, null, null, null, null, null);
    verifyNoInteractions(products);
  }

  @Test
  void hoursAreLoadedOnlyForThePage() {
    sample();
    service.stores(null, null, null, null, null, null, null, 0, 2);
    verify(repository).hoursOf(argThatSize(2));
  }

  private static Collection<UUID> argThatSize(int size) {
    return org.mockito.ArgumentMatchers.argThat(c -> c != null && c.size() == size);
  }

  private void invalid(Runnable call) {
    var failure = assertThrows(DomainException.class, call::run);
    assertEquals("INVALID_QUERY", failure.code());
    assertEquals(DomainException.Kind.INVALID, failure.kind());
  }

  @Test
  void badInputAnswersInvalidQuery() {
    invalid(() -> service.stores(null, null, null, "PLATINUM", null, null, null, null, null));
    invalid(() -> service.stores(null, null, null, null, "CHEAPEST", null, null, null, null));
    invalid(() -> service.stores("x".repeat(101), null, null, null, null, null, null, null, null));
    invalid(() -> service.stores(null, null, null, null, null, 33.0, null, null, null));
    invalid(() -> service.stores(null, null, null, null, null, null, 36.0, null, null));
    invalid(() -> service.stores(null, null, null, null, "NEAREST", null, null, null, null));
    invalid(() -> service.stores(null, null, null, null, "NEAREST", 33.0, null, null, null));
    invalid(() -> service.stores(null, null, null, null, null, 91.0, 36.0, null, null));
    invalid(() -> service.stores(null, null, null, null, null, 33.0, 181.0, null, null));
    invalid(() -> service.stores(null, null, null, null, null, null, null, -1, null));
    invalid(() -> service.stores(null, null, null, null, null, null, null, 10_001, null));
    invalid(() -> service.stores(null, null, null, null, null, null, null, null, 0));
    invalid(() -> service.stores(null, null, null, null, null, null, null, null, 51));
    verifyNoInteractions(repository);
  }

  // ---- sort=RANDOM with a seed ----

  /** Ten partners, one store each, the tiers mixed (partner 1 to 3 gold, 4 and 5 silver, 6 bronze, the rest regular). */
  void tenPartners() {
    for (int p = 1; p <= 10; p++) {
      String tier = p <= 3 ? "GOLD" : p <= 5 ? "SILVER" : p == 6 ? "BRONZE" : null;
      store("متجر " + p, p, tier, tier == null ? null : TODAY.plusDays(30), "10", 0.1);
    }
  }

  private List<String> random(String tier, String seed, Integer offset, Integer limit) {
    return names(service.stores(null, null, null, tier, "RANDOM", null, null, offset, limit, null, seed));
  }

  @Test
  void theRandomSortPagesThroughOneStableListForOneSeed() {
    tenPartners();
    var all = random(null, "5", null, 50);
    assertEquals(10, all.size());
    assertEquals(10, new HashSet<>(all).size());
    var joined = new ArrayList<String>();
    for (int offset = 0; offset < 12; offset += 3) joined.addAll(random(null, "5", offset, 3));
    assertEquals(all, joined, "pages of 3 give the whole list, with no repeat and no gap");
    assertEquals(10, service.stores(null, null, null, null, "RANDOM", null, null, 3, 3, null, "5").total());
    assertNotEquals(all, random(null, "6", null, 50), "another seed, another order");
    assertEquals(TODAY, service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "5").day());
  }

  @Test
  void theRandomSortHasNoTierPriority() {
    tenPartners();
    var tiers = new HashSet<String>();
    for (int seed = 0; seed < 30; seed++)
      tiers.add(service.stores(null, null, null, null, "RANDOM", null, null, 0, 1, null, String.valueOf(seed))
          .items().getFirst().tier());
    assertTrue(tiers.size() >= 3, "the first store comes from several tiers: " + tiers);
  }

  @Test
  void theRandomSortKeepsEveryFilterAndStillMixesTheTiersOfFeatured() {
    tenPartners();
    var firstTiers = new HashSet<String>();
    for (int seed = 0; seed < 30; seed++) {
      var page = service.stores(null, null, null, "FEATURED", "RANDOM", null, null, null, null, null,
          String.valueOf(seed));
      assertEquals(6, page.total(), "only the featured partners, counted after the filter");
      assertTrue(page.items().stream().noneMatch(i -> "REGULAR".equals(i.tier())));
      firstTiers.add(page.items().getFirst().tier());
    }
    assertTrue(firstTiers.size() >= 2, "gold is not always first: " + firstTiers);
    assertEquals(1, service.stores(null, null, null, "BRONZE", "RANDOM", null, null, null, null, null, "1").total());
  }

  @Test
  void theRandomSortNeedsASeedFromZeroToTwoToThe31stMinusOne() {
    tenPartners();
    invalid(() -> service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, null));
    invalid(() -> service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, " "));
    invalid(() -> service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "-1"));
    invalid(() -> service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "2147483648"));
    invalid(() -> service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "abc"));
    invalid(() -> service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "1.5"));
    invalid(() -> service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "99999999999999999999"));
    invalid(() -> service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "٣"));
    // A seed given with another sort is ignored, but still has to be in range.
    invalid(() -> service.stores(null, null, null, null, "NAME", null, null, null, null, null, "-1"));
    invalid(() -> service.stores(null, null, null, null, null, null, null, null, null, null, "2147483648"));
    verifyNoInteractions(repository);
    assertEquals(10, service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "0").total());
    assertEquals(10, service.stores(null, null, null, null, "RANDOM", null, null, null, null, null, "2147483647").total());
  }

  @Test
  void aSeedIsIgnoredByEveryOtherSortAndTheDefaultOrderIsUnchanged() {
    sample();
    for (String sort : new String[] {"DISCOUNT_DESC", "NAME", null}) {
      assertEquals(names(service.stores(null, null, null, null, sort, null, null, null, null)),
          names(service.stores(null, null, null, null, sort, null, null, null, null, null, "123")), String.valueOf(sort));
    }
    var page = service.stores(null, null, null, null, null, null, null, null, null, null, "123");
    assertEquals(List.of("GOLD", "GOLD", "SILVER", "BRONZE", "REGULAR", "REGULAR"),
        page.items().stream().map(PublicStoreItem::tier).toList());
  }

  @Test
  void aPartnersStoresStayTogetherWhenShuffled() {
    sample();
    store("ذهبي 1 فرع", 1, "GOLD", TODAY.plusDays(40), "5", 0.4);
    for (int seed = 0; seed < 20; seed++) {
      var list = random(null, String.valueOf(seed), null, 50);
      assertEquals(list.indexOf("ذهبي 1") + 1, list.indexOf("ذهبي 1 فرع"), "seed " + seed);
    }
  }

  @Test
  void aHundredCharactersOfTextAreAllowed() {
    service.stores("x".repeat(100), null, null, null, null, null, null, null, null);
    verify(repository).directoryRows(eq("x".repeat(100)), any(), any(), any());
  }

  // ---- Home featured partners ----

  @Test
  void oneCardPerGoldPartnerWithItsStoreCountAndNoOtherTier() {
    store("ذهبي أ", 1, "GOLD", TODAY.plusDays(9), "5", 0.1);
    store("ذهبي ب", 1, "GOLD", TODAY.plusDays(9), "5", 0.2);
    store("فضي", 2, "SILVER", TODAY.plusDays(9), "5", 0.3);
    store("عادي", 3, null, null, "5", 0.4);
    store("منتهي", 4, "GOLD", TODAY.minusDays(1), "5", 0.5);
    var cards = service.featuredPartners(null, null).items();
    assertEquals(List.of("ذهبي أ"), cards.stream().map(c -> c.name()).toList(), "silver and expired gold are left out");
    assertEquals(List.of(2), cards.stream().map(c -> c.storeCount()).toList());
    assertEquals(List.of("GOLD"), cards.stream().map(c -> c.tier()).toList());
    assertEquals(List.of(8), cards.stream().map(c -> c.pointsPercent()).toList());
    assertNull(cards.getFirst().logoUrl());
  }

  @Test
  void theHomeSectionTakesAtMostThreeAndLimitMayStillBeOneToSix() {
    for (int i = 1; i <= 9; i++) store("ذهبي " + i, i, "GOLD", TODAY.plusDays(9), "5", 0.1);
    assertEquals(3, service.featuredPartners(null, null).items().size());
    assertEquals(3, service.featuredPartners(null, 3).items().size());
    assertEquals(3, service.featuredPartners(null, 6).items().size(), "older apps asking for six get three");
    assertEquals(2, service.featuredPartners(null, 2).items().size());
    invalid(() -> service.featuredPartners(null, 0));
    invalid(() -> service.featuredPartners(null, 7));
  }

  @Test
  void theHomeSectionIsTheFirstPartnersOfTheViewAllList() {
    for (int i = 1; i <= 4; i++) store("ذهبي " + i, i, "GOLD", TODAY.plusDays(9), "5", 0.1 * i);
    store("فضي", 5, "SILVER", TODAY.plusDays(9), "5", 0.5);
    var cards = service.featuredPartners(null, null).items().stream().map(c -> c.name()).toList();
    var all = names(service.stores(null, null, null, null, null, null, null, null, null));
    assertEquals(all.subList(0, 3), cards, "the same three lead the default stores list on the same day");
  }

  // ---- Home featured partners: distance from the viewer's position ----

  private static final UUID CITY_A = new UUID(3, 1), CITY_B = new UUID(3, 2);

  /** A gold store of the partner in the given city; latitude null means no map point. */
  private DirectoryRow goldIn(UUID city, String name, int partner, BigDecimal latitude) {
    var row = new DirectoryRow(new UUID(0, next++), new UUID(1, partner), name, new UUID(2, 1), "مطاعم",
        new BigDecimal("5"), "GOLD", TODAY.plusDays(40), SINCE.plusSeconds(partner * 86_400L), null, city, "دمشق",
        "المزة", null, latitude, latitude == null ? null : new BigDecimal("36.3"), null, null);
    rows.add(row);
    return row;
  }

  private static int metres(double lat, DirectoryRow store) {
    return PartnerTiers.haversine(lat, 36.3, store.latitude().doubleValue(), store.longitude().doubleValue());
  }

  @Test
  void theCardCarriesTheDistanceToTheNearestOfItsPartnersStoresWithAMapPoint() {
    var far = store("ذهبي بعيد", 1, "GOLD", TODAY.plusDays(40), "5", 0.9);
    var near = store("ذهبي قريب", 1, "GOLD", TODAY.plusDays(40), "5", 0.1);
    var middle = store("ذهبي وسط", 1, "GOLD", TODAY.plusDays(40), "5", 0.4);
    var cards = service.featuredPartners(null, null, 33.0, 36.3).items();
    assertEquals(1, cards.size());
    assertEquals(3, cards.getFirst().storeCount());
    assertEquals(metres(33.0, near), cards.getFirst().distanceMeters());
    assertTrue(cards.getFirst().distanceMeters() < metres(33.0, middle));
    assertTrue(metres(33.0, middle) < metres(33.0, far));
    // The nearest store is not the card's own (first) store: the card says where the partner is closest.
    assertNotEquals(near.id(), cards.getFirst().storeId());
  }

  @Test
  void aStoreWithoutAMapPointIsIgnoredAndAPartnerWithNoneHasNoDistance() {
    var mapped = store("ذهبي أ", 1, "GOLD", TODAY.plusDays(40), "5", 0.5);
    add("ذهبي أ بلا موقع", 1, "GOLD", TODAY.plusDays(40), "5", null);
    add("ذهبي ب بلا موقع", 2, "GOLD", TODAY.plusDays(40), "5", null);
    var byPartner = new HashMap<UUID, Integer>();
    service.featuredPartners(null, null, 33.0, 36.3).items().forEach(c -> byPartner.put(c.partnerId(), c.distanceMeters()));
    assertEquals(metres(33.0, mapped), byPartner.get(new UUID(1, 1)));
    assertTrue(byPartner.containsKey(new UUID(1, 2)));
    assertNull(byPartner.get(new UUID(1, 2)), "none of its stores has a map point");
  }

  @Test
  void onlyTheStoresTheRepositoryListsForTheCityCount() {
    var near = goldIn(CITY_B, "ذهبي في حلب", 1, new BigDecimal("33.1"));
    var far = goldIn(CITY_A, "ذهبي في دمشق", 1, new BigDecimal("33.9"));
    when(repository.directoryRows(any(), eq(CITY_A), any(), any())).thenReturn(List.of(far));
    var inCity = service.featuredPartners(CITY_A, null, 33.0, 36.3).items().getFirst();
    assertEquals(1, inCity.storeCount());
    assertEquals(metres(33.0, far), inCity.distanceMeters());
    var everywhere = service.featuredPartners(null, null, 33.0, 36.3).items().getFirst();
    assertEquals(2, everywhere.storeCount());
    assertEquals(metres(33.0, near), everywhere.distanceMeters());
  }

  @Test
  void withoutAPositionNoCardHasADistance() {
    store("ذهبي 1", 1, "GOLD", TODAY.plusDays(40), "5", 0.1);
    store("ذهبي 2", 2, "GOLD", TODAY.plusDays(40), "5", 0.2);
    var cards = service.featuredPartners(null, null).items();
    assertEquals(2, cards.size());
    cards.forEach(c -> assertNull(c.distanceMeters()));
    service.featuredPartners(null, null, null, null).items().forEach(c -> assertNull(c.distanceMeters()));
  }

  @Test
  void aBadPositionIsInvalidQueryBeforeAnyRead() {
    store("ذهبي", 1, "GOLD", TODAY.plusDays(40), "5", 0.1);
    invalid(() -> service.featuredPartners(null, null, 33.0, null));
    invalid(() -> service.featuredPartners(null, null, null, 36.3));
    invalid(() -> service.featuredPartners(null, null, 90.1, 36.3));
    invalid(() -> service.featuredPartners(null, null, -90.1, 36.3));
    invalid(() -> service.featuredPartners(null, null, 33.0, 180.1));
    invalid(() -> service.featuredPartners(null, null, 33.0, -180.1));
    invalid(() -> service.featuredPartners(null, null, Double.NaN, 36.3));
    invalid(() -> service.featuredPartners(null, null, 33.0, Double.NaN));
    invalid(() -> service.featuredPartners(null, null, Double.POSITIVE_INFINITY, 36.3));
    verifyNoInteractions(repository, ratings);
    // The edges are valid, exactly as for the stores list.
    service.featuredPartners(null, null, 90.0, 180.0);
    service.featuredPartners(null, null, -90.0, -180.0);
  }

  @Test
  void aBadPositionIsRefusedExactlyAsTheStoresListRefusesIt() {
    store("ذهبي", 1, "GOLD", TODAY.plusDays(40), "5", 0.1);
    record Position(Double lat, Double lng) {}
    for (var p : List.of(new Position(33.0, null), new Position(null, 36.3), new Position(91.0, 0.0),
        new Position(0.0, -181.0), new Position(Double.NaN, 0.0), new Position(0.0, Double.NaN),
        new Position(90.0, 180.0), new Position(-90.0, -180.0), new Position(0.0, 0.0))) {
      String viaStores = refusal(() -> service.stores(null, null, null, null, null, p.lat(), p.lng(), null, null));
      String viaHome = refusal(() -> service.featuredPartners(null, null, p.lat(), p.lng()));
      assertEquals(viaStores, viaHome, p.toString());
    }
  }

  private static String refusal(Runnable call) {
    try {
      call.run();
      return "accepted";
    } catch (DomainException e) {
      return e.kind() + " " + e.code();
    }
  }

  @Test
  void thePositionNeverChangesWhichPartnersComeBackOrTheirOrder() {
    // Many gold partners with several stores each, at distances that disagree with the daily order.
    for (int partner = 1; partner <= 8; partner++)
      for (int branch = 0; branch < 3; branch++)
        store("ذهبي " + partner + "-" + branch, partner, "GOLD", TODAY.plusDays(40), "5", 0.05 * ((partner * 7 + branch * 3) % 11));
    store("فضي", 20, "SILVER", TODAY.plusDays(40), "5", 0.01);
    store("عادي", 21, null, null, "5", 0.02);
    for (Integer limit : Arrays.asList(null, 1, 2, 3, 6)) {
      var without = service.featuredPartners(null, limit).items();
      for (double[] position : new double[][] {{33.0, 36.3}, {33.9, 36.3}, {0.0, 0.0}, {-45.0, 170.0}, {90.0, 180.0}}) {
        var with = service.featuredPartners(null, limit, position[0], position[1]).items();
        assertEquals(without.stream().map(PartnerDirectoryServiceTest::withoutDistance).toList(),
            with.stream().map(PartnerDirectoryServiceTest::withoutDistance).toList(),
            "limit " + limit + " at " + position[0] + "," + position[1]);
        with.forEach(c -> assertNotNull(c.distanceMeters()));
      }
    }
    var order = service.featuredPartners(null, null).items().stream().map(c -> c.partnerId()).toList();
    assertEquals(3, order.size());
    var dayOrder = names(service.stores(null, null, null, null, null, null, null, null, 3));
    assertEquals(dayOrder.getFirst().split("-")[0], service.featuredPartners(null, null, 33.0, 36.3).items().getFirst().name().split("-")[0]);
  }

  private static com.jovx.api.partners.dto.PartnerDtos.FeaturedPartnerItem withoutDistance(
      com.jovx.api.partners.dto.PartnerDtos.FeaturedPartnerItem c) {
    return new com.jovx.api.partners.dto.PartnerDtos.FeaturedPartnerItem(c.storeId(), c.name(), c.categoryId(),
        c.category(), c.discountPercent(), c.tier(), c.pointsPercent(), c.logoUrl(), c.cityId(), c.cityName(),
        c.storeCount(), c.partnerId(), c.ratingAverage(), c.ratingCount(), null, c.whatsappPhone());
  }

  @Test
  void thePositionIsNotPartOfTheQueryToTheRepository() {
    store("ذهبي", 1, "GOLD", TODAY.plusDays(40), "5", 0.1);
    service.featuredPartners(CITY_A, 3);
    service.featuredPartners(CITY_A, 3, 33.0, 36.3);
    verify(repository, times(2)).directoryRows(null, CITY_A, null, Set.of());
    verify(repository, never()).hoursOf(any());
  }

  @Test
  void aControlCharacterInTheTextIsRefusedBeforeAnyQuery() {
    for (String bad : List.of("a\u0000b", "\u0000", "tab\there", "line\nbreak", "del\u007F"))
      invalid(() -> service.stores(bad, null, null, null, null, null, null, null, null));
    verifyNoInteractions(repository, products);
  }

  @Test
  void theNameSortFollowsArabicCollationNotCodePoints() {
    store("بب", 1, null, null, "5", 0.1);
    store("بَ", 2, null, null, "5", 0.2); // ب with a fatha: sorts before «بب» in Arabic, after it by code point
    store("ت", 3, null, null, "5", 0.3);
    store("أ", 4, null, null, "5", 0.4);
    assertEquals(List.of("أ", "بَ", "بب", "ت"),
        names(service.stores(null, null, null, null, "NAME", null, null, null, null)));
  }

  @Test
  void regularPartnersInTheDefaultOrderAreByCollatedName() {
    store("بب", 1, null, null, "5", 0.1);
    store("بَ", 2, null, null, "5", 0.2);
    assertEquals(List.of("بَ", "بب"), names(service.stores(null, null, null, null, null, null, null, null, null)));
  }

  @Test
  void eachStoreCarriesItsPartnersRatingReadOnceForThePage() {
    sample();
    store("ذهبي 1 فرع", 1, "GOLD", TODAY.plusDays(40), "5", 0.6);
    var gold = new UUID(1, 1);
    when(ratings.summaries(any())).thenReturn(Map.of(gold,
        new com.jovx.api.partners.api.PartnerRatingSummaries.RatingSummary(new BigDecimal("4.3"), 7)));

    var page = service.stores(null, null, null, null, null, null, null, null, null);

    verify(ratings, times(1)).summaries(any());
    for (var item : page.items()) {
      assertNotNull(item.partnerId());
      if (item.partnerId().equals(gold)) {
        assertEquals(new BigDecimal("4.3"), item.ratingAverage());
        assertEquals(7, item.ratingCount());
      } else {
        assertNull(item.ratingAverage(), "no visible rating");
        assertEquals(0, item.ratingCount());
      }
    }
    var home = service.featuredPartners(null, null);
    var card = home.items().stream().filter(c -> gold.equals(c.partnerId())).findFirst().orElseThrow();
    assertEquals(7, card.ratingCount());
    verify(ratings, times(2)).summaries(any());
  }

  @Test
  void anEmptyPageAsksNothingAboutRatings() {
    assertEquals(0, service.stores(null, null, null, null, null, null, null, null, null).items().size());
    verifyNoInteractions(ratings);
  }

  // ---- open now (owner decisions 2026-12-04); the clock reads Tuesday 12:00 in Damascus ----

  static List<com.jovx.api.partners.model.PartnerModels.StoreHours> week(String opens, String closes) {
    var days = new ArrayList<com.jovx.api.partners.model.PartnerModels.StoreHours>();
    for (int d = 1; d <= 7; d++)
      days.add(new com.jovx.api.partners.model.PartnerModels.StoreHours(d, false, LocalTime.parse(opens),
          LocalTime.parse(closes)));
    return days;
  }

  @Test
  void openNowKeepsOnlyOpenStoresCountsThemAndLeavesOutStoresWithoutHours() {
    var open = store("مفتوح", 1, null, null, "5", 0.1);
    var gold = store("ذهبي مفتوح", 2, "GOLD", TODAY.plusDays(10), "5", 0.2);
    var shut = store("مغلق", 3, null, null, "5", 0.3);
    store("بلا ساعات", 4, null, null, "5", 0.4);
    var night = store("ليلي", 5, null, null, "5", 0.5);
    when(repository.hoursOf(any())).thenReturn(Map.of(open.id(), week("09:00", "17:00"), gold.id(),
        week("11:59", "12:01"), shut.id(), week("13:00", "23:00"), night.id(), week("20:00", "04:00")));

    var page = service.stores(null, null, null, null, null, null, null, null, null, "true");
    assertEquals(2, page.total());
    assertEquals(List.of("ذهبي مفتوح", "مفتوح"), names(page), "the tier order still applies");
    assertEquals(7, page.items().getFirst().hours().size());
    verify(repository, times(1)).hoursOf(any());

    var byName = service.stores(null, null, null, null, "NAME", null, null, 0, 1, "true");
    assertEquals(2, byName.total(), "total counts after the filter, not the page");
    assertEquals(1, byName.items().size());
    assertEquals(1, service.stores(null, null, null, "GOLD", null, null, null, null, null, "true").total());

    for (String none : new String[] {null, "", "false"})
      assertEquals(5, service.stores(null, null, null, null, null, null, null, null, null, none).total(), none);
    for (String bad : List.of("TRUE", "1", "yes", "on", "x"))
      assertEquals("INVALID_QUERY", assertThrows(DomainException.class,
          () -> service.stores(null, null, null, null, null, null, null, null, null, bad)).code(), bad);
  }

  // ---- one store ----

  /** The row replaced by the same store with this store contact phone and this partner contact phone. */
  DirectoryRow withPhones(DirectoryRow row, String storePhone, String partnerPhone) {
    var changed = new DirectoryRow(row.id(), row.partnerId(), row.name(), row.categoryId(), row.category(),
        row.discountPercent(), row.tier(), row.tierUntil(), row.tierSince(), storePhone, row.cityId(), row.cityName(),
        row.addressName(), row.addressDetails(), row.latitude(), row.longitude(), row.description(), partnerPhone);
    rows.replaceAll(r -> r.id().equals(row.id()) ? changed : r);
    return changed;
  }

  PublicStoreItem listed(DirectoryRow row) {
    return service.stores(null, null, null, null, null, null, null, null, null).items().stream()
        .filter(i -> i.id().equals(row.id())).findFirst().orElseThrow();
  }

  String code(Runnable call) {
    return assertThrows(DomainException.class, call::run).code();
  }

  @Test
  void oneStoreIsExactlyTheItemTheListHasForIt() {
    sample();
    for (var row : List.copyOf(rows)) assertEquals(listed(row), service.store(row.id(), null, null), row.name());
    // The tier in force today, not the stored one: the expired gold is regular here as in the list.
    var expired = rows.stream().filter(r -> r.name().equals("منتهي")).findFirst().orElseThrow();
    assertEquals("REGULAR", service.store(expired.id(), null, null).tier());
  }

  @Test
  void oneStoreWithLatAndLngIsTheListItemWithItsDistance() {
    sample();
    var row = rows.get(2);
    var expected = service.stores(null, null, null, null, null, 33.0, 36.3, null, null).items().stream()
        .filter(i -> i.id().equals(row.id())).findFirst().orElseThrow();
    var item = service.store(row.id(), 33.0, 36.3);
    assertEquals(expected, item);
    assertNotNull(item.distanceMeters());
    assertNull(service.store(row.id(), null, null).distanceMeters());
  }

  @Test
  void aStoreWithoutAMapPointHasNoDistanceEvenWithLatAndLng() {
    var row = add("بلا موقع", 8, null, null, "10", null);
    assertNull(service.store(row.id(), 33.0, 36.3).distanceMeters());
  }

  @Test
  void oneStoreReadsOnlyThatStoreItsHoursAndItsPartnersRating() {
    sample();
    var row = rows.get(1);
    service.store(row.id(), null, null);
    verify(repository).directoryRow(row.id());
    verify(repository, never()).directoryRows(any(), any(), any(), any());
    verify(repository).hoursOf(List.of(row.id()));
    verify(ratings).summaries(Set.of(row.partnerId()));
    verifyNoInteractions(products);
  }

  @Test
  void oneStoreCarriesItsPartnerAndRatingAndHours() {
    var row = store("ذهبي", 1, "GOLD", TODAY.plusDays(40), "5", 0.4);
    var hours = List.of(new com.jovx.api.partners.model.PartnerModels.StoreHours(1, false,
        LocalTime.of(9, 0), LocalTime.of(17, 0)));
    when(repository.hoursOf(any())).thenReturn(Map.of(row.id(), hours));
    when(ratings.summaries(any())).thenReturn(Map.of(row.partnerId(),
        new com.jovx.api.partners.api.PartnerRatingSummaries.RatingSummary(new BigDecimal("4.5"), 12)));
    var item = service.store(row.id(), null, null);
    assertEquals(row.partnerId(), item.partnerId());
    assertEquals(new BigDecimal("4.5"), item.ratingAverage());
    assertEquals(12, item.ratingCount());
    assertEquals(hours, item.hours());
    assertNull(item.favourite());
    assertEquals(listed(row), item);
  }

  @Test
  void anUnknownStoreAndAStoreTheListHidesAreStoreNotFound() {
    sample();
    var failure = assertThrows(DomainException.class, () -> service.store(UUID.randomUUID(), null, null));
    assertEquals(DomainException.Kind.NOT_FOUND, failure.kind());
    assertEquals("STORE_NOT_FOUND", failure.code());
    // A store the list would not show (suspended, or of an inactive partner) is not in the rows at all.
    var hidden = rows.removeLast();
    assertTrue(service.stores(null, null, null, null, null, null, null, 0, 50).items().stream()
        .noneMatch(i -> i.id().equals(hidden.id())));
    assertEquals("STORE_NOT_FOUND", code(() -> service.store(hidden.id(), null, null)));
  }

  @Test
  void oneStoreChecksLatAndLngAsTheListDoesBeforeReadingAnything() {
    sample();
    var id = rows.getFirst().id();
    for (Double[] bad : new Double[][] {{33.0, null}, {null, 36.3}, {91.0, 36.3}, {-91.0, 36.3}, {33.0, 181.0},
        {33.0, -181.0}, {Double.NaN, 36.3}, {33.0, Double.NaN}})
      assertEquals("INVALID_QUERY", code(() -> service.store(id, bad[0], bad[1])), Arrays.toString(bad));
    assertEquals("INVALID_QUERY", code(() -> service.stores(null, null, null, null, null, 33.0, null, null, null)));
    verify(repository, never()).directoryRow(any());
    assertNotNull(service.store(id, 90.0, 180.0));
    assertNotNull(service.store(id, -90.0, -180.0));
  }

  @Test
  void whatsappPhoneIsThePartnersOwnContactPhoneAsStored() {
    var row = store("متجر", 1, null, null, "5", 0.1);
    assertNull(service.store(row.id(), null, null).whatsappPhone(), "the partner has no contact phone");
    var changed = withPhones(row, null, "+963944123456");
    assertEquals("+963944123456", service.store(changed.id(), null, null).whatsappPhone());
    assertEquals("+963944123456", listed(changed).whatsappPhone());
    assertEquals(listed(changed), service.store(changed.id(), null, null), "the list and the store read agree");
  }

  @Test
  void theStoresOwnContactPhoneNeverFeedsWhatsappPhone() {
    var row = store("متجر", 1, null, null, "5", 0.1);
    var onlyStore = withPhones(row, "0944 123 456", null);
    var item = service.store(onlyStore.id(), null, null);
    assertEquals("0944 123 456", item.contactPhone(), "the store's phone is sent as stored");
    assertNull(item.whatsappPhone(), "no partner phone, no WhatsApp number, whatever the store has");
    var both = withPhones(onlyStore, "0933 000 000", "+201001234567");
    var other = service.store(both.id(), null, null);
    assertEquals("0933 000 000", other.contactPhone());
    assertEquals("+201001234567", other.whatsappPhone());
  }

  @Test
  void everyStoreOfAPartnerCarriesTheSamePartnerNumberAndAnotherPartnerItsOwn() {
    var a1 = store("أ 1", 1, null, null, "5", 0.1);
    var a2 = store("أ 2", 1, null, null, "5", 0.2);
    var b1 = store("ب 1", 2, null, null, "5", 0.3);
    a1 = withPhones(a1, null, "+963944111111");
    a2 = withPhones(a2, null, "+963944111111");
    b1 = withPhones(b1, null, "+963944222222");
    assertEquals("+963944111111", listed(a1).whatsappPhone());
    assertEquals("+963944111111", listed(a2).whatsappPhone());
    assertEquals("+963944222222", listed(b1).whatsappPhone());
  }

  @Test
  void theHomeFeaturedCardCarriesThePartnersNumberOrNull() {
    var gold = store("ذهبي", 1, "GOLD", TODAY.plusDays(40), "5", 0.1);
    var plain = store("ذهبي آخر", 2, "GOLD", TODAY.plusDays(40), "5", 0.2);
    withPhones(gold, "0944 000 000", "+963944123456");
    var cards = service.featuredPartners(null, null).items();
    assertEquals(2, cards.size());
    for (var card : cards)
      assertEquals(card.partnerId().equals(gold.partnerId()) ? "+963944123456" : null, card.whatsappPhone());
  }

  @Test
  void theApprovedLogoAndTheThreeLinksReachTheListTheStoreAndTheFeaturedCard() {
    when(images.publicUrl(any())).thenAnswer(call -> "https://cdn.test/" + call.getArgument(0));
    var plain = add("بلا شعار", 7, "GOLD", TODAY.plusDays(5), "5", new BigDecimal("33.1"));
    var row = new DirectoryRow(plain.id(), plain.partnerId(), "بشعار", plain.categoryId(), plain.category(),
        plain.discountPercent(), plain.tier(), plain.tierUntil(), plain.tierSince(), null, plain.cityId(),
        plain.cityName(), plain.addressName(), null, plain.latitude(), plain.longitude(), null, null,
        "store-logos/a/b.jpg", "https://instagram.com/a", null, "https://a.com");
    rows.clear();
    rows.add(row);
    var item = service.stores(null, null, null, null, null, null, null, null, null).items().getFirst();
    assertEquals("https://cdn.test/store-logos/a/b.jpg", item.logoUrl());
    assertEquals("https://instagram.com/a", item.instagramUrl());
    assertNull(item.facebookUrl());
    assertEquals("https://a.com", item.websiteUrl());
    assertEquals(item, service.store(row.id(), null, null));
    assertEquals("https://cdn.test/store-logos/a/b.jpg",
        service.featuredPartners(null, null).items().getFirst().logoUrl());
    // A store without logo and links shows none.
    rows.clear();
    rows.add(plain);
    var bare = service.stores(null, null, null, null, null, null, null, null, null).items().getFirst();
    assertNull(bare.logoUrl());
    assertNull(bare.instagramUrl());
    assertNull(bare.websiteUrl());
  }
}
