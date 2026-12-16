package com.jovx.api.partners.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.model.PartnerModels.DirectoryStore;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;

/** Tier expiry at Damascus midnight, the daily rotation, and the order of the public list (owner decisions 2026-12-01). */
class PartnerTiersTest {
  private static final Instant SINCE = Instant.parse("2026-01-01T00:00:00Z");

  private static UUID id(int n) {
    return new UUID(0, n);
  }

  /** A store of partner {@code partner}; tiers entered one day apart in the order of {@code partner}. */
  private static DirectoryStore store(int n, int partner, PartnerTier tier, String name) {
    return new DirectoryStore(id(n), id(1000 + partner), name, id(7), "مطاعم", new BigDecimal("10"), tier,
        tier.featured() ? SINCE.plusSeconds(partner * 86_400L) : null, null, id(8), "دمشق", "المزة", null,
        new BigDecimal("33.5"), new BigDecimal("36.3"), null, null);
  }

  private static List<String> names(List<DirectoryStore> rows) {
    return rows.stream().map(DirectoryStore::name).toList();
  }

  // ---- expiry ----

  @Test
  void aTierLastsThroughItsWholeLastDayInDamascusAndIsRegularFromMidnight() {
    var until = LocalDate.of(2026, 12, 31);
    var lastMoment = Clock.fixed(Instant.parse("2026-12-31T20:59:59Z"), ZoneOffset.UTC); // 23:59:59 in Damascus (UTC+3)
    var midnight = Clock.fixed(Instant.parse("2026-12-31T21:00:00Z"), ZoneOffset.UTC); // 00:00:00 on 1 January
    assertEquals(LocalDate.of(2026, 12, 31), PartnerTiers.today(lastMoment));
    assertEquals(PartnerTier.GOLD, PartnerTiers.effective("GOLD", until, PartnerTiers.today(lastMoment)));
    assertEquals(LocalDate.of(2027, 1, 1), PartnerTiers.today(midnight));
    assertEquals(PartnerTier.REGULAR, PartnerTiers.effective("GOLD", until, PartnerTiers.today(midnight)));
  }

  @Test
  void noTierOrAnUnreadableOneIsRegular() {
    var today = LocalDate.of(2026, 12, 1);
    assertEquals(PartnerTier.REGULAR, PartnerTiers.effective(null, null, today));
    assertEquals(PartnerTier.REGULAR, PartnerTiers.effective("GOLD", null, today));
    assertEquals(PartnerTier.REGULAR, PartnerTiers.effective("PLATINUM", today.plusDays(5), today));
  }

  @Test
  void theDayNumberIsTheDamascusEpochDay() {
    var clock = Clock.fixed(Instant.parse("2026-12-01T21:30:00Z"), ZoneOffset.UTC); // already 2 December in Damascus
    assertEquals(LocalDate.of(2026, 12, 2).toEpochDay(), PartnerTiers.day(clock));
  }

  // ---- granting ----

  @Test
  void aTierNeedsAnExpiryFromTodayToFiveYears() {
    var today = LocalDate.of(2026, 12, 1);
    assertNull(PartnerTiers.validateGrant(PartnerTier.GOLD, today, today), "today is allowed");
    assertNull(PartnerTiers.validateGrant(PartnerTier.SILVER, today.plusYears(5), today));
    assertEquals("INVALID_TIER_EXPIRY", PartnerTiers.validateGrant(PartnerTier.GOLD, null, today));
    assertEquals("INVALID_TIER_EXPIRY", PartnerTiers.validateGrant(PartnerTier.BRONZE, today.minusDays(1), today));
    assertEquals("INVALID_TIER_EXPIRY", PartnerTiers.validateGrant(PartnerTier.GOLD, today.plusYears(5).plusDays(1), today));
  }

  @Test
  void makingARegularPartnerTakesNoExpiryAndRefusesOne() {
    var today = LocalDate.of(2026, 12, 1);
    assertNull(PartnerTiers.validateGrant(PartnerTier.REGULAR, null, today));
    assertEquals("INVALID_TIER_EXPIRY", PartnerTiers.validateGrant(PartnerTier.REGULAR, today.plusDays(3), today));
  }

  // ---- rotation ----

  private List<DirectoryStore> threeGold() {
    return List.of(store(1, 1, PartnerTier.GOLD, "A"), store(2, 2, PartnerTier.GOLD, "B"),
        store(3, 3, PartnerTier.GOLD, "C"));
  }

  @Test
  void goldPartnersTakeTurnsADayAtATime() {
    assertEquals(List.of("B", "C", "A"), names(PartnerTiers.order(threeGold(), 1)));
    assertEquals(List.of("C", "A", "B"), names(PartnerTiers.order(threeGold(), 2)));
    assertEquals(List.of("A", "B", "C"), names(PartnerTiers.order(threeGold(), 3)));
    assertEquals(List.of("B", "C", "A"), names(PartnerTiers.order(threeGold(), 4)));
  }

  @Test
  void thePositionDoesNotDependOnTheOrderTheRowsArriveIn() {
    var shuffled = new ArrayList<>(threeGold());
    Collections.reverse(shuffled);
    assertEquals(names(PartnerTiers.order(threeGold(), 5)), names(PartnerTiers.order(shuffled, 5)));
  }

  @Test
  void aNegativeDayStillRotatesInsideTheList() {
    assertEquals(List.of("A", "B", "C"), names(PartnerTiers.order(threeGold(), -3)));
    assertEquals(List.of("B", "C", "A"), names(PartnerTiers.order(threeGold(), -2)));
  }

  @Test
  void goldThenSilverThenBronzeThenRegularEachRotatingOnItsOwn() {
    var rows = List.of(
        store(10, 10, PartnerTier.REGULAR, "ب عادي"), store(11, 11, PartnerTier.REGULAR, "أ عادي"),
        store(20, 20, PartnerTier.BRONZE, "برونزي 1"), store(21, 21, PartnerTier.BRONZE, "برونزي 2"),
        store(30, 30, PartnerTier.SILVER, "فضي"),
        store(1, 1, PartnerTier.GOLD, "ذهبي 1"), store(2, 2, PartnerTier.GOLD, "ذهبي 2"));
    assertEquals(List.of("ذهبي 2", "ذهبي 1", "فضي", "برونزي 2", "برونزي 1", "أ عادي", "ب عادي"),
        names(PartnerTiers.order(rows, 1)));
    assertEquals(List.of("ذهبي 1", "ذهبي 2", "فضي", "برونزي 1", "برونزي 2", "أ عادي", "ب عادي"),
        names(PartnerTiers.order(rows, 2)));
  }

  @Test
  void aPartnersStoresStayTogetherAndFollowTheirNameOrder() {
    var rows = List.of(store(1, 1, PartnerTier.GOLD, "A2"), store(2, 2, PartnerTier.GOLD, "B"),
        store(3, 1, PartnerTier.GOLD, "A1"), store(4, 3, PartnerTier.GOLD, "C"));
    assertEquals(List.of("A1", "A2", "B", "C"), names(PartnerTiers.order(rows, 3)));
    assertEquals(List.of("B", "C", "A1", "A2"), names(PartnerTiers.order(rows, 1)));
  }

  @Test
  void regularPartnersAreNotRotatedByDay() {
    var rows = List.of(store(2, 2, PartnerTier.REGULAR, "ب"), store(1, 1, PartnerTier.REGULAR, "أ"),
        store(3, 3, PartnerTier.REGULAR, "ت"));
    for (long day : new long[] {0, 1, 2, 19_000})
      assertEquals(List.of("أ", "ب", "ت"), names(PartnerTiers.order(rows, day)));
  }

  @Test
  void pagesCutFromOneDaysOrderNeverRepeatOrSkipAStore() {
    var rows = new ArrayList<DirectoryStore>();
    for (int i = 1; i <= 7; i++) rows.add(store(i, i, PartnerTier.GOLD, "G" + i));
    var all = PartnerTiers.order(rows, 20_000);
    var pages = new ArrayList<DirectoryStore>();
    for (int from = 0; from < all.size(); from += 3)
      pages.addAll(PartnerTiers.order(rows, 20_000).stream().skip(from).limit(3).toList());
    assertEquals(names(all), names(pages));
    assertEquals(7, new HashSet<>(names(pages)).size());
  }

  @Test
  void aPartnerEnteringATierShiftsTheBaseListOnce() {
    var before = List.of(store(1, 1, PartnerTier.GOLD, "A"), store(2, 2, PartnerTier.GOLD, "B"));
    var after = new ArrayList<>(before);
    after.add(store(3, 3, PartnerTier.GOLD, "C"));
    assertEquals(List.of("B", "A"), names(PartnerTiers.order(before, 1)));
    assertEquals(List.of("B", "C", "A"), names(PartnerTiers.order(after, 1)), "known one-off jump when a partner joins");
  }

  // ---- featured section ----

  @Test
  void theHomeSectionHasOneCardPerGoldPartnerWithItsStoreCountAndNoOtherTier() {
    var rows = List.of(
        store(1, 1, PartnerTier.GOLD, "ذهبي أ"), store(2, 1, PartnerTier.GOLD, "ذهبي ب"),
        store(3, 2, PartnerTier.SILVER, "فضي"), store(4, 3, PartnerTier.BRONZE, "برونزي"),
        store(5, 4, PartnerTier.REGULAR, "عادي"));
    var cards = PartnerTiers.featuredPartners(rows, 0, 6);
    assertEquals(List.of("ذهبي أ"), cards.stream().map(c -> c.store().name()).toList());
    assertEquals(List.of(2), cards.stream().map(PartnerTiers.FeaturedCard::storeCount).toList());
  }

  @Test
  void theThreeCardsAreTheFirstGoldPartnersOfTheListAndMoveOnePlaceADay() {
    var rows = new ArrayList<DirectoryStore>();
    for (int i = 1; i <= 5; i++) rows.add(store(i, i, PartnerTier.GOLD, "G" + i));
    rows.add(store(6, 1, PartnerTier.GOLD, "G1 فرع")); // a gold partner with two stores is still one card
    rows.add(store(7, 7, PartnerTier.SILVER, "S"));
    List<UUID> previous = null;
    for (long day = 0; day < 6; day++) {
      var cards = PartnerTiers.featuredPartners(rows, day, 6).stream().map(c -> c.store().partnerId()).toList();
      var listPartners = PartnerTiers.order(rows, day).stream().map(DirectoryStore::partnerId).distinct().limit(3).toList();
      assertEquals(listPartners, cards, "day " + day + ": the first three partners of the default list");
      if (previous != null) assertEquals(previous.subList(1, 3), cards.subList(0, 2), "one place per day");
      previous = cards;
    }
  }

  @Test
  void theHomeSectionStopsAtTheLimit() {
    var rows = new ArrayList<DirectoryStore>();
    for (int i = 1; i <= 9; i++) rows.add(store(i, i, PartnerTier.GOLD, "G" + i));
    assertEquals(3, PartnerTiers.featuredPartners(rows, 0, 6).size(), "never more than three");
    assertEquals(2, PartnerTiers.featuredPartners(rows, 0, 2).size());
    assertEquals(2, PartnerTiers.featuredPartners(rows.subList(0, 2), 0, 6).size(), "fewer gold partners, fewer cards");
  }

  @Test
  void viewAllListsEveryStoreOfTheFeaturedPartnersInTheSectionsOrder() {
    var rows = List.of(store(1, 1, PartnerTier.GOLD, "ذهبي أ"), store(2, 1, PartnerTier.GOLD, "ذهبي ب"),
        store(3, 2, PartnerTier.SILVER, "فضي"), store(4, 4, PartnerTier.REGULAR, "عادي"));
    assertEquals(List.of("ذهبي أ", "ذهبي ب", "فضي"), names(PartnerTiers.featuredStores(rows, 0)));
    var cards = PartnerTiers.featuredPartners(rows, 7, 6);
    assertEquals(cards.get(0).store().partnerId(), PartnerTiers.featuredStores(rows, 7).get(0).partnerId());
  }

  @Test
  void theDailyPartnerOrderListsEveryPartnerOnceAndMarksTheHomeCards() {
    var rows = new ArrayList<DirectoryStore>();
    for (int i = 1; i <= 4; i++) rows.add(store(i, i, PartnerTier.GOLD, "G" + i));
    rows.add(store(5, 1, PartnerTier.GOLD, "G1 فرع")); // two stores, one partner
    rows.add(store(6, 6, PartnerTier.SILVER, "S"));
    rows.add(store(7, 7, PartnerTier.BRONZE, "B"));
    rows.add(store(8, 8, PartnerTier.REGULAR, "ب"));
    rows.add(store(9, 9, PartnerTier.REGULAR, "أ"));
    for (long day = 0; day < 5; day++) {
      var partners = PartnerTiers.dailyPartners(rows, day);
      assertEquals(PartnerTiers.order(rows, day).stream().map(DirectoryStore::partnerId).distinct().toList(),
          partners.stream().map(p -> p.partnerId()).toList(), "day " + day + ": the order of the stores list");
      assertEquals(PartnerTiers.featuredPartners(rows, day, 3).stream().map(c -> c.store().partnerId()).toList(),
          partners.stream().filter(p -> p.homeFeatured()).map(p -> p.partnerId()).toList(),
          "day " + day + ": the marked partners are the Home cards");
      assertEquals(List.of(PartnerTier.GOLD, PartnerTier.GOLD, PartnerTier.GOLD, PartnerTier.GOLD, PartnerTier.SILVER,
          PartnerTier.BRONZE, PartnerTier.REGULAR, PartnerTier.REGULAR), partners.stream().map(p -> p.tier()).toList());
    }
    assertEquals(List.of(id(1009), id(1008)), PartnerTiers.dailyPartners(rows, 0).stream()
        .filter(p -> p.tier() == PartnerTier.REGULAR).map(p -> p.partnerId()).toList(), "regular partners by store name");
    assertTrue(PartnerTiers.dailyPartners(List.of(), 0).isEmpty());
  }

  @Test
  void noFeaturedPartnerMeansAnEmptySection() {
    assertTrue(PartnerTiers.featuredPartners(List.of(store(1, 1, PartnerTier.REGULAR, "x")), 0, 6).isEmpty());
    assertTrue(PartnerTiers.featuredPartners(List.of(store(1, 1, PartnerTier.SILVER, "s"),
        store(2, 2, PartnerTier.BRONZE, "b")), 0, 6).isEmpty(), "silver and bronze never fill the section");
    assertTrue(PartnerTiers.featuredPartners(List.of(), 0, 6).isEmpty());
  }

  // ---- distance ----

  @Test
  void haversineMeasuresMetresOnTheGlobe() {
    assertEquals(0, PartnerTiers.haversine(33.5, 36.3, 33.5, 36.3));
    // Damascus to Aleppo is about 313 km in a straight line.
    int km = PartnerTiers.haversine(33.5138, 36.2765, 36.2021, 37.1343) / 1000;
    assertTrue(km >= 305 && km <= 320, "was " + km);
    // One degree of latitude is about 111.2 km.
    int metres = PartnerTiers.haversine(10, 20, 11, 20);
    assertTrue(Math.abs(metres - 111_195) < 200, "was " + metres);
  }
}
