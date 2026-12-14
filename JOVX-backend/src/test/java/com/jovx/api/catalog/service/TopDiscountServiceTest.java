package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.dto.CatalogDtos.TopDiscountItem;
import com.jovx.api.catalog.model.CatalogModels.*;
import com.jovx.api.catalog.model.TopDiscounts;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.cache.InMemorySharedCache;
import com.jovx.api.common.cache.SharedCache;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.util.*;
import org.junit.jupiter.api.Test;

class TopDiscountServiceTest {
  static final UUID DAMASCUS = UUID.randomUUID(), ALEPPO = UUID.randomUUID();
  static final UUID SWEETS = UUID.fromString("7f0b1c1e-0001-4a00-8000-000000000001");
  static final UUID DRINKS = UUID.fromString("7f0b1c1e-0002-4a00-8000-000000000002");

  /** A clock the test moves by hand. */
  static final class Hands extends Clock {
    Instant now;
    Hands(String start) { now = Instant.parse(start); }
    @Override public Instant instant() { return now; }
    @Override public ZoneId getZone() { return ZoneId.of("UTC"); }
    @Override public Clock withZone(ZoneId zone) { return this; }
  }

  final CatalogRepository repository = mock(CatalogRepository.class);
  final PartnerLookup partners = mock(PartnerLookup.class);
  final ImageStore images = mock(ImageStore.class);
  final Hands clock = new Hands("2026-11-30T09:00:00Z");
  final InMemorySharedCache shared = new InMemorySharedCache();
  final TopDiscountCache cache = new TopDiscountCache(shared, Duration.ofHours(1));
  final TopDiscountService service =
      new TopDiscountService(repository, partners, images, cache, clock, new BigDecimal("5"));
  final List<ListedStore> stores = new ArrayList<>();
  final List<TopOffer> offers = new ArrayList<>();

  TopDiscountServiceTest() {
    when(partners.listedStores()).thenReturn(stores);
    when(repository.topOffers(any(), any(), any(), any())).thenReturn(offers);
    when(repository.categories(false)).thenReturn(List.of(new Category(SWEETS, "حلويات", 1, true), new Category(DRINKS, "مشروبات", 2, false)));
    when(repository.images(anyCollection())).thenReturn(Map.of());
    when(images.publicUrl(any())).thenAnswer(i -> "https://img.test/" + i.getArgument(0));
  }

  /** One partner with one store in the city and one approved product there. */
  TopOffer offer(String name, UUID city, UUID category, long price, long memberPrice) {
    var store = new ListedStore(UUID.randomUUID(), UUID.randomUUID(), "متجر " + name, city, "مدينة", new BigDecimal("10"), PartnerTier.REGULAR);
    stores.add(store);
    var product = new Product(UUID.randomUUID(), UUID.randomUUID(), store.id(), store.partnerId(), category, name, null,
        price, "SYP", null, 200, false, null, ReviewStatus.APPROVED, null, true, 1, clock.now, clock.now);
    var offer = new TopOffer(product, memberPrice, city);
    offers.add(offer);
    return offer;
  }

  List<String> names(UUID city, Integer limit) {
    return service.topDiscounts(city, limit).items().stream().map(TopDiscountItem::name).toList();
  }

  @Test
  void anItemCarriesWhatTheHomeCardShows() {
    var kunafa = offer("كنافة", DAMASCUS, SWEETS, 30_000, 24_750);
    var id = kunafa.product().id();
    when(repository.images(List.of(id))).thenReturn(Map.of(id, List.of(
        new ProductImage(UUID.randomUUID(), id, 0, "products/" + id + "/a.jpg", "image/jpeg", 10))));

    var item = service.topDiscounts(null, null).items().getFirst();

    assertEquals(new TopDiscountItem(id, "كنافة", kunafa.product().storeId(), "متجر كنافة", SWEETS, "حلويات", 30_000,
        24_750, "SYP", 17, 600, List.of("https://img.test/products/" + id + "/a.jpg"), false), item,
        "17.5% shows as 17; nobody is featured yet; the 200 points the test partner set are below the 2% base"
            + " minimum of 30,000 (600), which is what a member earns");
  }

  @Test
  void theRepositoryIsAskedForTheListedStoresWithTheirMinimumCityAndTheFloor() {
    var one = offer("كنافة", DAMASCUS, SWEETS, 1000, 800);
    service.topDiscounts(null, null);
    var store = stores.getFirst();
    verify(repository).topOffers(List.of(store.id()), List.of(new BigDecimal("10")), List.of(DAMASCUS), new BigDecimal("5"));
    assertEquals(one.product().name(), names(null, null).getFirst());
  }

  @Test
  void theCityComesFirstAndOtherCitiesFillTheRest() {
    offer("حلب القوي", ALEPPO, SWEETS, 1000, 400);
    offer("دمشق", DAMASCUS, DRINKS, 1000, 900);
    assertEquals(List.of("حلب القوي", "دمشق"), names(DAMASCUS, null), "both fit; the list is shown biggest discount first");
    assertEquals(List.of("حلب القوي", "دمشق"), names(null, null), "without a city only the discount counts");
    assertEquals(names(null, null), names(UUID.randomUUID(), null), "a city without offers gets every city");
  }

  @Test
  void aCityWithManyPartnersKeepsThemAheadOfStrongerPartnersElsewhere() {
    int cityPartners = TopDiscounts.TOP_SLOTS + 1; // the fixed places and one turn place
    for (int i = 0; i < cityPartners; i++) offer("دمشق " + i, DAMASCUS, SWEETS, 1000, 900 - i); // 10% and more
    for (int i = 0; i < TopDiscounts.SLOTS * 2; i++) offer("حلب " + i, ALEPPO, DRINKS, 1000, 400 - i); // 60% and more

    var inDamascus = names(DAMASCUS, null);

    assertEquals(TopDiscounts.SLOTS, inDamascus.size());
    assertEquals(cityPartners, inDamascus.stream().filter(n -> n.startsWith("دمشق")).count(), "all of the city's partners are in");
    assertEquals(TopDiscounts.SLOTS - cityPartners, inDamascus.stream().filter(n -> n.startsWith("حلب")).count(),
        "elsewhere only fills the turn places the city left");
    assertTrue(inDamascus.subList(0, TopDiscounts.SLOTS - cityPartners).stream().allMatch(n -> n.startsWith("حلب")),
        "shown biggest discount first, so Aleppo's 60% comes before the city's 10%");
    var anywhere = names(null, null);
    assertEquals(TopDiscounts.TOP_SLOTS, anywhere.stream().limit(TopDiscounts.TOP_SLOTS).filter(n -> n.startsWith("حلب")).count(),
        "without a city the biggest discounts take the fixed places");
  }

  @Test
  void limitTakesTheFirstSlotsOfTheSameListAndMustBeOneToEight() {
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    offer("ب", DAMASCUS, DRINKS, 1000, 600);
    assertEquals(List.of("أ"), names(null, 1));
    assertEquals(List.of("أ", "ب"), names(null, TopDiscounts.SLOTS));
    for (Integer bad : List.of(0, TopDiscounts.SLOTS + 1, -1)) {
      var refused = assertThrows(DomainException.class, () -> service.topDiscounts(null, bad));
      assertEquals("INVALID_QUERY", refused.code());
      assertEquals(DomainException.Kind.INVALID, refused.kind());
    }
  }

  @Test
  void limitIsAPrefixOfTheSameListForEveryValue() {
    for (int i = 0; i < TopDiscounts.SLOTS + 5; i++) offer("شريك " + i, i % 2 == 0 ? DAMASCUS : ALEPPO, SWEETS, 1000, 500 + i);
    var full = names(DAMASCUS, null);
    assertEquals(TopDiscounts.SLOTS, full.size());
    assertEquals(full, names(DAMASCUS, TopDiscounts.SLOTS));
    for (int limit = 1; limit <= TopDiscounts.SLOTS; limit++)
      assertEquals(full.subList(0, limit), names(DAMASCUS, limit), "limit " + limit);
  }

  @Test
  void theCandidatesComeFromTheSharedCacheUntilSomethingChanges() {
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    assertEquals(List.of("أ"), names(null, null));
    names(DAMASCUS, 3);
    offer("ب", DAMASCUS, DRINKS, 1000, 400); // in the database, but nothing announced the change
    assertEquals(List.of("أ"), names(null, null), "still the stored answer");
    verify(repository, times(1)).topOffers(any(), any(), any(), any());
    assertEquals(Duration.ofHours(1), shared.ttls.get(TopDiscountCache.NAME), "it expires by itself after an hour");

    cache.changed();
    assertEquals(List.of("ب", "أ"), names(null, null), "the change is visible at once");
    verify(repository, times(2)).topOffers(any(), any(), any(), any());
  }

  @Test
  void aChangeCommittedWhileLoadingKeepsTheOldDataOutOfTheCache() {
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    when(repository.topOffers(any(), any(), any(), any())).thenAnswer(i -> {
      cache.changed(); // somebody commits a change after this load started reading
      return offers;
    });
    assertEquals(List.of("أ"), names(null, null), "this request still gets an answer");
    assertEquals(0, shared.writes, "but what it read may be older than the change, so it is not stored");
    assertTrue(shared.values.isEmpty());
  }

  @Test
  void aNewSyrianDayIgnoresYesterdaysEntrySoTheRotationTurnsAtMidnight() {
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    clock.now = Instant.parse("2026-11-30T20:58:00Z"); // 23:58 in Syria
    names(null, null);
    clock.now = Instant.parse("2026-11-30T20:59:59Z");
    names(null, null);
    verify(repository, times(1)).topOffers(any(), any(), any(), any());
    clock.now = Instant.parse("2026-11-30T21:00:00Z"); // midnight in Syria, two minutes into the stored entry
    names(null, null);
    verify(repository, times(2)).topOffers(any(), any(), any(), any());
  }

  @Test
  void withoutACacheOrWhileItDoesNotAnswerEveryRequestLoadsFromTheDatabase() {
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    shared.answers = false;
    assertEquals(List.of("أ"), names(null, null));
    assertEquals(List.of("أ"), names(null, null));
    verify(repository, times(2)).topOffers(any(), any(), any(), any());
    assertEquals(0, shared.writes);

    var direct = new TopDiscountService(repository, partners, images,
        new TopDiscountCache(new SharedCache.Off(), Duration.ofHours(1)), clock, new BigDecimal("5"));
    assertEquals(1, direct.topDiscounts(null, null).items().size());
    assertEquals(1, direct.topDiscounts(null, null).items().size());
    verify(repository, times(4)).topOffers(any(), any(), any(), any());
  }

  @Test
  void anEntryThatCannotBeReadIsLoadedAgainAndReplaced() {
    shared.values.put(TopDiscountCache.NAME, "{\"day\":\"not a number\"");
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    assertEquals(List.of("أ"), names(null, null));
    assertTrue(shared.values.get(TopDiscountCache.NAME).startsWith("{\"day\":"), shared.values.toString());
    names(null, null);
    verify(repository, times(1)).topOffers(any(), any(), any(), any());
  }

  @Test
  void theDailyTurnFollowsTheSyrianCalendarDay() {
    for (int i = 0; i < TopDiscounts.TOP_SLOTS; i++) offer("قوي " + i, DAMASCUS, SWEETS, 1000, 100 + i * 10);
    int ring = TopDiscounts.TURN_SLOTS * 3; // every other partner is shown one day in three
    for (int i = 0; i < ring; i++) offer("عادي " + i, DAMASCUS, DRINKS, 1000, 900);
    clock.now = Instant.parse("2026-11-30T09:00:00Z");
    var morning = names(null, null);
    clock.now = Instant.parse("2026-11-30T20:59:00Z");
    assertEquals(morning, names(null, null), "the same list all day");

    var turns = new TreeMap<String, Integer>();
    var previous = new HashSet<String>();
    for (int day = 0; day < 3; day++) {
      clock.now = Instant.parse("2026-11-30T21:00:00Z").plus(Duration.ofDays(day)); // midnight in Syria: a new day
      var shown = names(null, null);
      assertEquals(TopDiscounts.SLOTS, shown.size());
      assertEquals(TopDiscounts.TOP_SLOTS, shown.stream().filter(n -> n.startsWith("قوي")).count(), "the biggest discounts stay every day");
      var today = new HashSet<>(shown.stream().filter(n -> n.startsWith("عادي")).toList());
      assertEquals(TopDiscounts.TURN_SLOTS, today.size());
      assertTrue(Collections.disjoint(previous, today), "other partners enter every day");
      today.forEach(n -> turns.merge(n, 1, Integer::sum));
      previous = today;
    }
    assertEquals(ring, turns.size(), "every partner had a turn within the three days");
    assertTrue(turns.values().stream().allMatch(c -> c == 1));
  }

  @Test
  void anEntrySelectedWithAnotherMinimumPercentIsNotUsedAndImageAddressesAreBuiltPerRequest() {
    var kunafa = offer("كنافة", DAMASCUS, SWEETS, 1000, 900);
    var id = kunafa.product().id();
    when(repository.images(List.of(id))).thenReturn(Map.of(id, List.of(
        new ProductImage(UUID.randomUUID(), id, 0, "products/" + id + "/a.jpg", "image/jpeg", 10))));
    assertEquals(List.of("كنافة"), names(null, null));
    assertFalse(shared.values.get(TopDiscountCache.NAME).contains("https://"), "storage keys are stored, not addresses");
    assertEquals(List.of("https://img.test/products/" + id + "/a.jpg"), service.topDiscounts(null, null).items().getFirst().imageUrls());

    var stricter = new TopDiscountService(repository, partners, images, cache, clock, new BigDecimal("20"));
    assertEquals(List.of(), stricter.topDiscounts(null, null).items(), "10% no longer qualifies: the 5% entry is ignored");
    verify(repository, times(2)).topOffers(any(), any(), any(), any());
  }

  @Test
  void aFailedLoadFailsTheRequestAndStoresNothing() {
    when(partners.listedStores()).thenThrow(new IllegalStateException("database down"));
    assertThrows(IllegalStateException.class, () -> service.topDiscounts(null, null));
    assertEquals(0, shared.writes);
    doReturn(stores).when(partners).listedStores();
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    assertEquals(List.of("أ"), names(null, null), "the next request loads again");
  }

  @Test
  void anOfferBelowTheFloorIsDroppedEvenIfTheQueryReturnedIt() {
    offer("4.6%", DAMASCUS, SWEETS, 1000, 954);
    offer("5%", DAMASCUS, DRINKS, 1000, 950);
    assertEquals(List.of("5%"), names(null, null));
  }

  @Test
  void noListedStoreMeansAnEmptyListWithoutAskingForProducts() {
    assertEquals(List.of(), service.topDiscounts(DAMASCUS, null).items());
    verify(repository, never()).topOffers(any(), any(), any(), any());
  }

  @Test
  void aFloorOutsideZeroToHundredStopsTheStart() {
    for (String bad : List.of("-1", "100.5"))
      assertThrows(IllegalStateException.class, () -> new TopDiscountService(repository, partners, images, cache, clock,
          new BigDecimal(bad)));
  }

  /** Like {@link #offer} but the partner has a tier: the points shown become what the member earns there. */
  TopOffer offerOfTier(String name, UUID city, UUID category, long price, long memberPrice, PartnerTier tier, long points) {
    var offer = offer(name, city, category, price, memberPrice);
    var plain = stores.removeLast();
    stores.add(new ListedStore(plain.id(), plain.partnerId(), plain.name(), plain.cityId(), plain.cityName(),
        plain.minimumDiscountPercent(), tier));
    var p = offer.product();
    offers.removeLast();
    var withPoints = new Product(p.id(), p.requestId(), p.storeId(), p.partnerId(), p.categoryId(), p.name(), null,
        p.priceAmount(), "SYP", null, points, false, null, ReviewStatus.APPROVED, null, true, 1, clock.now, clock.now);
    var result = new TopOffer(withPoints, memberPrice, city);
    offers.add(result);
    return result;
  }

  @Test
  void aTierRaisesTheDisplayedPointsToItsMinimumAndANormalPartnerKeepsItsOwn() {
    offerOfTier("ذهبي", DAMASCUS, SWEETS, 10_000, 5_000, PartnerTier.GOLD, 200);
    offerOfTier("سخي", DAMASCUS, DRINKS, 10_000, 6_000, PartnerTier.GOLD, 1_500);
    offerOfTier("عادي", DAMASCUS, SWEETS, 10_000, 7_000, PartnerTier.REGULAR, 200);
    var points = new HashMap<String, Long>();
    service.topDiscounts(null, null).items().forEach(i -> points.put(i.name(), i.points()));
    assertEquals(800L, points.get("ذهبي"), "8% of 10,000 beats the 200 the partner set");
    assertEquals(1_500L, points.get("سخي"), "a higher setting is kept");
    assertEquals(200L, points.get("عادي"));
  }

  @Test
  void aTierDoesNotChangeTheRankingOnlyTheBiggestDiscountDecides() {
    offerOfTier("خصم صغير لذهبي", DAMASCUS, SWEETS, 10_000, 9_000, PartnerTier.GOLD, 200);
    offerOfTier("خصم كبير لعادي", DAMASCUS, DRINKS, 10_000, 5_000, PartnerTier.REGULAR, 200);
    assertEquals(List.of("خصم كبير لعادي", "خصم صغير لذهبي"), names(null, null));
    assertTrue(service.topDiscounts(null, null).items().stream().noneMatch(TopDiscountItem::featured),
        "tiers are not wired into the featured slots of this list");
  }
}
