package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.dto.CatalogDtos.TopDiscountItem;
import com.jovx.api.catalog.model.CatalogModels.*;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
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
  final TopDiscountService service =
      new TopDiscountService(repository, partners, images, clock, new BigDecimal("5"), Duration.ofMinutes(5));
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
    var store = new ListedStore(UUID.randomUUID(), UUID.randomUUID(), "متجر " + name, city, "مدينة", new BigDecimal("10"));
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
        24_750, "SYP", 17, 200, List.of("https://img.test/products/" + id + "/a.jpg"), false), item,
        "17.5% shows as 17; nobody is featured yet");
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
    assertEquals(List.of("دمشق", "حلب القوي"), names(DAMASCUS, null));
    assertEquals(List.of("حلب القوي", "دمشق"), names(null, null), "without a city only the discount counts");
    assertEquals(names(null, null), names(UUID.randomUUID(), null), "a city without offers gets every city");
  }

  @Test
  void limitTakesTheFirstSlotsOfTheSameListAndMustBeOneToEight() {
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    offer("ب", DAMASCUS, DRINKS, 1000, 600);
    assertEquals(List.of("أ"), names(null, 1));
    assertEquals(List.of("أ", "ب"), names(null, 8));
    for (Integer bad : List.of(0, 9, -1)) {
      var refused = assertThrows(DomainException.class, () -> service.topDiscounts(null, bad));
      assertEquals("INVALID_QUERY", refused.code());
      assertEquals(DomainException.Kind.INVALID, refused.kind());
    }
  }

  @Test
  void theCandidatesAreLoadedOnceInFiveMinutes() {
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    names(null, null);
    names(DAMASCUS, 3);
    offer("ب", DAMASCUS, DRINKS, 1000, 400);
    clock.now = clock.now.plusSeconds(299);
    assertEquals(List.of("أ"), names(null, null), "still the kept answer");
    verify(repository, times(1)).topOffers(any(), any(), any(), any());

    clock.now = clock.now.plusSeconds(1);
    assertEquals(List.of("ب", "أ"), names(null, null));
    verify(repository, times(2)).topOffers(any(), any(), any(), any());
  }

  @Test
  void aNewSyrianDayDropsTheKeptAnswerSoTheRotationTurnsAtMidnight() {
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    clock.now = Instant.parse("2026-11-30T20:58:00Z"); // 23:58 in Syria
    names(null, null);
    clock.now = Instant.parse("2026-11-30T20:59:59Z");
    names(null, null);
    verify(repository, times(1)).topOffers(any(), any(), any(), any());
    clock.now = Instant.parse("2026-11-30T21:00:00Z"); // midnight in Syria, two minutes into the kept answer
    names(null, null);
    verify(repository, times(2)).topOffers(any(), any(), any(), any());
  }

  @Test
  void theDailyTurnFollowsTheSyrianCalendarDay() {
    offer("الأقوى", DAMASCUS, UUID.randomUUID(), 1000, 100);
    offer("الثاني", DAMASCUS, UUID.randomUUID(), 1000, 200);
    for (int i = 0; i < 9; i++) offer("فئة " + i, DAMASCUS, UUID.randomUUID(), 1000, 700);
    clock.now = Instant.parse("2026-11-30T09:00:00Z");
    var morning = names(null, null);
    clock.now = Instant.parse("2026-11-30T20:59:00Z");
    assertEquals(morning, names(null, null), "the same order all day");
    clock.now = Instant.parse("2026-11-30T21:00:00Z");
    var nextDay = names(null, null);
    assertEquals(morning.subList(0, 2), nextDay.subList(0, 2));
    assertEquals(morning.subList(3, 8), nextDay.subList(2, 7), "every rotating category moved up one slot");
  }

  @Test
  void aFailedLoadServesTodaysLastAnswerForAShortWhileAndFailsWhenThereIsNone() {
    when(partners.listedStores()).thenThrow(new IllegalStateException("database down"));
    assertThrows(IllegalStateException.class, () -> service.topDiscounts(null, null), "nothing to fall back on");

    doReturn(stores).when(partners).listedStores();
    offer("أ", DAMASCUS, SWEETS, 1000, 500);
    assertEquals(List.of("أ"), names(null, null));
    clock.now = clock.now.plusSeconds(300);
    doThrow(new IllegalStateException("database down")).when(partners).listedStores();
    assertEquals(List.of("أ"), names(null, null), "the last answer of the same day");
    assertEquals(List.of("أ"), names(null, null));
    verify(partners, times(3)).listedStores(); // the second request did not retry the failed load
    clock.now = clock.now.plus(TopDiscountService.RETRY_AFTER_FAILURE);
    doReturn(stores).when(partners).listedStores();
    offer("ب", DAMASCUS, DRINKS, 1000, 400);
    assertEquals(List.of("ب", "أ"), names(null, null), "the next load is tried again shortly after");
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
      assertThrows(IllegalStateException.class, () -> new TopDiscountService(repository, partners, images, clock,
          new BigDecimal(bad), Duration.ofMinutes(5)));
  }
}
