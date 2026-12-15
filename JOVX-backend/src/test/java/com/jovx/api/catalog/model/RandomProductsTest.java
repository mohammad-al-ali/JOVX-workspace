package com.jovx.api.catalog.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.model.RecommendedProducts.Item;
import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import java.time.Instant;
import java.util.*;
import java.util.function.LongFunction;
import org.junit.jupiter.api.Test;

/**
 * The Store's "all" tab order, sort=RANDOM (owner decisions 2026-12-15): the first 20 places go to the featured
 * partners in rounds, the rest is shuffled by the seed, products in stock before products out of stock.
 *
 * <p>A product is written as a code {@code partner * 100 + n}: product 203 is the third newest of partner 2.
 */
class RandomProductsTest {
  static final Instant NEWEST = Instant.parse("2026-12-01T00:00:00Z");
  static final UUID CATEGORY = new UUID(2, 2);
  static final int PLACES = RandomProducts.FEATURED_PLACES;

  static UUID partner(int n) { return new UUID(1, n); }

  static UUID product(int code) { return new UUID(3, code); }

  /** An in-stock product of partner {@code code / 100}; a smaller {@code code % 100} is a newer product. */
  static Item item(int code) {
    return new Item(product(code), partner(code / 100), CATEGORY, NEWEST.minusSeconds(code % 100), false);
  }

  static Item soldOut(int code) {
    return new Item(product(code), partner(code / 100), CATEGORY, NEWEST.minusSeconds(code % 100), true);
  }

  static RankedPartner ranked(int n, PartnerTier tier) { return new RankedPartner(partner(n), tier, false); }

  /** Products {@code partner01 .. partnerNN}. */
  static List<Item> products(int partner, int count) {
    var items = new ArrayList<Item>();
    for (int i = 1; i <= count; i++) items.add(item(partner * 100 + i));
    return items;
  }

  static List<Integer> codes(List<UUID> ids) {
    return ids.stream().map(id -> (int) id.getLeastSignificantBits()).toList();
  }

  static List<Integer> order(long day, long seed, List<RankedPartner> partners, List<Item> items) {
    return codes(RandomProducts.order(items, partners, day, seed));
  }

  static List<Integer> featuredOf(List<Integer> order) {
    return order.subList(0, Math.min(PLACES, order.size()));
  }

  /** What the shuffle alone gives for these items: the reference the random part is compared with. */
  static List<Integer> shuffled(long seed, List<Item> items) {
    return items.stream().sorted(Comparator.<Item>comparingLong(i -> RandomProducts.shuffleKey(seed, i.productId()))
        .thenComparing(i -> i.productId().toString())).map(i -> (int) i.productId().getLeastSignificantBits()).toList();
  }

  static <T> List<T> concat(List<? extends T> a, List<? extends T> b) {
    var all = new ArrayList<T>(a);
    all.addAll(b);
    return all;
  }

  @Test
  void roundsGiveOneProductPerFeaturedPartnerGoldThenSilverThenBronzeAndTheRestIsShuffled() {
    // The partners come in a scrambled order: the rounds still put gold first, then silver, then bronze.
    var partners = List.of(ranked(3, PartnerTier.BRONZE), ranked(4, PartnerTier.REGULAR),
        ranked(2, PartnerTier.SILVER), ranked(1, PartnerTier.GOLD));
    var items = new ArrayList<Item>();
    items.addAll(products(1, 3));
    items.addAll(products(2, 2));
    items.addAll(products(3, 1));
    items.addAll(products(4, 2));

    var out = order(0, 7, partners, items);

    assertEquals(List.of(101, 201, 301, 102, 202, 103), out.subList(0, 6),
        "round 1: gold, silver, bronze; round 2: gold, silver; round 3: gold");
    assertEquals(shuffled(7, products(4, 2)), out.subList(6, 8), "the regular partner's products follow, shuffled");
    assertEquals(8, out.size());
  }

  @Test
  void insideATierThePartnersKeepTheirOrderOfToday() {
    var partners = List.of(ranked(2, PartnerTier.GOLD), ranked(1, PartnerTier.GOLD), ranked(3, PartnerTier.GOLD));
    var items = new ArrayList<Item>();
    for (int p = 1; p <= 3; p++) items.addAll(products(p, 2));

    assertEquals(List.of(201, 101, 301, 202, 102, 302), order(0, 1, partners, items), "2, 1, 3 as the daily order says");
    assertEquals(List.of(101, 201, 301, 102, 202, 302), order(0, 1, List.of(ranked(1, PartnerTier.GOLD),
        ranked(2, PartnerTier.GOLD), ranked(3, PartnerTier.GOLD)), items));
  }

  @Test
  void aPartnerThatRanOutOfProductsDropsOutOfTheLaterRounds() {
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.GOLD));
    var items = concat(products(1, 1), products(2, 3));

    assertEquals(List.of(101, 201, 202, 203), order(0, 1, partners, items));
  }

  @Test
  void aPartnersOwnProductsTakeDailyTurns() {
    // Two gold partners with 30 products each: 10 rounds fill the 20 places, each partner gives 10 a day.
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.GOLD));
    var items = concat(products(1, 30), products(2, 30));

    var day0 = featuredOf(order(0, 5, partners, items));
    var day1 = featuredOf(order(1, 5, partners, items));
    var day2 = featuredOf(order(2, 5, partners, items));
    var day3 = featuredOf(order(3, 5, partners, items));

    assertEquals(List.of(101, 201, 102, 202, 103, 203, 104, 204, 105, 205, 106, 206, 107, 207, 108, 208, 109, 209, 110,
        210), day0, "today the newest ten of each");
    assertEquals(List.of(111, 211, 112, 212, 113, 213, 114, 214, 115, 215, 116, 216, 117, 217, 118, 218, 119, 219, 120,
        220), day1, "tomorrow the next ten");
    assertEquals(111 + 9, day1.get(18));
    assertEquals(121, day2.get(0), "and the day after");
    assertEquals(day0, day3, "then the turns start again");
    var seen = new TreeSet<Integer>();
    seen.addAll(day0); seen.addAll(day1); seen.addAll(day2);
    assertEquals(60, seen.size(), "in three days every product of both partners had its place");
  }

  @Test
  void theDailyStepOfAPartnersProductsIsWhatItGave() {
    // Partner 1 has 30 products and partner 2 has 3: rounds 1-3 give 6 places, partner 1 fills the other 14, so it
    // gives 17 and the window moves by 17, not by 20 or by 1: three days cover its 30 products 17 * 3 = 51 times
    // in all, each of them once or twice.
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.GOLD));
    var items = concat(products(1, 30), products(2, 3));
    var counts = new HashMap<Integer, Integer>();
    for (long day = 0; day < 30; day++) {
      var places = featuredOf(order(day, 9, partners, items));
      assertEquals(20, places.size());
      assertEquals(17, places.stream().filter(c -> c / 100 == 1).count());
      for (int c : places) counts.merge(c, 1, Integer::sum);
    }
    for (int n = 1; n <= 30; n++) assertEquals(17, counts.get(100 + n), "product " + n + " over a full cycle of 30 days");
    assertEquals(30, counts.get(201));
  }

  @Test
  void moreFeaturedPartnersThanPlacesTakeDailyTurnsSoNoneIsLeftOut() {
    int partners = 25;
    var ranking = new ArrayList<RankedPartner>();
    var items = new ArrayList<Item>();
    for (int p = 1; p <= partners; p++) {
      ranking.add(ranked(p, PartnerTier.values()[p % 3]));
      items.addAll(products(p, 2));
    }
    LongFunction<List<Integer>> featuredPartners = day -> featuredOf(order(day, 3, ranking, items)).stream()
        .map(c -> c / 100).toList();

    int perDay = 0;
    var days = new HashMap<Integer, Integer>();
    for (long day = 0; day < 5; day++) {
      var today = featuredPartners.apply(day);
      assertEquals(PLACES, today.size());
      assertEquals(PLACES, new HashSet<>(today).size(), "one product each: " + today);
      for (int p : today) days.merge(p, 1, Integer::sum);
    }
    // 25 partners and a step of 20 places: the ring is covered after 5 days, each partner 4 times.
    for (int p = 1; p <= partners; p++) assertEquals(4, days.get(p), "partner " + p + " in 5 days");
    assertEquals(partners, days.size());
    assertEveryPartnerAppears(featuredPartners, partners, 5);
  }

  @Test
  void aFixedWindowOfPartnersWouldBeCaught() {
    // Mutation check: the same fairness assertion must fail for an order that always takes the same 20 partners.
    int partners = 25;
    LongFunction<List<Integer>> fixedWindow = day -> {
      var first = new ArrayList<Integer>();
      for (int p = 1; p <= PLACES; p++) first.add(p);
      return first;
    };
    var error = assertThrows(AssertionError.class, () -> assertEveryPartnerAppears(fixedWindow, partners, 5));
    assertTrue(error.getMessage().contains("never in the featured places"), error.getMessage());
  }

  /** Every partner 1..n is among the featured partners of some day in the first {@code days} days. */
  static void assertEveryPartnerAppears(LongFunction<List<Integer>> featuredOfDay, int partners, int days) {
    var seen = new HashSet<Integer>();
    for (long day = 0; day < days; day++) seen.addAll(featuredOfDay.apply(day));
    for (int p = 1; p <= partners; p++)
      assertTrue(seen.contains(p), "partner " + p + " was never in the featured places in " + days + " days");
  }

  @Test
  void withMoreThanTwentyPartnersEveryTierGetsItsShareAndTheDaysPlacesStayInTierOrder() {
    var ranking = new ArrayList<RankedPartner>();
    var items = new ArrayList<Item>();
    for (int p = 1; p <= 30; p++) {
      var tier = p <= 3 ? PartnerTier.GOLD : p <= 10 ? PartnerTier.SILVER : PartnerTier.BRONZE;
      ranking.add(ranked(p, tier));
      items.addAll(products(p, 1));
    }
    var days = new HashMap<Integer, Integer>();
    for (long day = 0; day < 30; day++) {
      var partners = featuredOf(order(day, 4, ranking, items)).stream().map(c -> c / 100).toList();
      assertEquals(PLACES, partners.size());
      assertEquals(partners.stream().sorted().toList(), partners, "gold, silver, bronze, each in the daily order");
      partners.forEach(p -> days.merge(p, 1, Integer::sum));
    }
    // 30 partners, window 20, step 20: over 30 days every partner (a gold one too) is featured exactly 20 times.
    for (int p = 1; p <= 30; p++) assertEquals(20, days.get(p), "partner " + p);
  }

  @Test
  void fewerFeaturedProductsThanPlacesLeaveTheRestToTheShuffle() {
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.BRONZE), ranked(3, PartnerTier.REGULAR));
    var items = new ArrayList<Item>();
    items.addAll(products(1, 2));
    items.addAll(products(2, 1));
    items.addAll(products(3, 30));

    var out = order(0, 11, partners, items);

    assertEquals(List.of(101, 201, 102), out.subList(0, 3));
    assertEquals(shuffled(11, products(3, 30)), out.subList(3, out.size()));
  }

  @Test
  void aFeaturedPartnersRemainingProductsJoinTheShuffleAfterTheTwentyPlaces() {
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.REGULAR));
    var items = concat(products(1, 25), products(2, 5));

    var out = order(0, 5, partners, items);

    assertEquals(IntRange.of(101, 120), out.subList(0, PLACES), "the gold partner takes the 20 places by itself");
    var rest = concat(products(1, 25).subList(20, 25), products(2, 5));
    assertEquals(shuffled(5, rest), out.subList(PLACES, out.size()),
        "its other five and the regular partner's five are shuffled together");
  }

  @Test
  void withNoFeaturedPartnerTheWholeListIsTheShuffle() {
    var partners = List.of(ranked(1, PartnerTier.REGULAR), ranked(2, PartnerTier.REGULAR));
    var items = concat(products(1, 30), products(2, 30));

    assertEquals(shuffled(42, items), order(0, 42, partners, items));
    assertEquals(shuffled(42, items), order(0, 42, List.of(), items), "partners the daily order does not know are regular");
  }

  @Test
  void aPartnerThatIsNotInTheDailyOrderIsNotFeatured() {
    var items = concat(products(1, 2), products(2, 2));
    assertEquals(shuffled(8, items), order(0, 8, List.of(ranked(2, PartnerTier.REGULAR)), items));
  }

  @Test
  void aProductOutOfStockNeverTakesAFeaturedPlaceAndEverythingInStockComesBeforeIt() {
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.SILVER), ranked(3, PartnerTier.REGULAR));
    // Partner 1: its newest product is sold out; partner 2 has nothing in stock; partner 3 is regular.
    var items = List.of(soldOut(101), item(102), item(103), soldOut(201), soldOut(202), item(301), soldOut(302));

    var out = order(0, 6, partners, items);

    assertEquals(List.of(102, 103), out.subList(0, 2), "the gold partner's in-stock products take the places");
    var stock = shuffled(6, List.of(item(301)));
    var sold = shuffled(6, List.of(soldOut(101), soldOut(201), soldOut(202), soldOut(302)));
    assertEquals(concat(stock, sold), out.subList(2, 7), "in stock first, then out of stock, each shuffled");
    assertEquals(7, out.size());
  }

  @Test
  void aFeaturedPartnerWithNothingInStockDoesNotUseAPlaceOrAWindowSlot() {
    var ranking = new ArrayList<RankedPartner>();
    var items = new ArrayList<Item>();
    for (int p = 1; p <= 20; p++) {
      ranking.add(ranked(p, PartnerTier.GOLD));
      items.addAll(products(p, 2));
    }
    ranking.add(ranked(21, PartnerTier.GOLD));
    items.add(soldOut(2101));
    for (long day = 0; day < 6; day++) {
      var out = order(day, 2, ranking, items);
      assertEquals(20, featuredOf(out).stream().map(c -> c / 100).distinct().count(), "twenty partners fit exactly");
      assertTrue(featuredOf(out).stream().noneMatch(c -> c / 100 == 21));
      assertEquals(2101, out.getLast(), "the only sold-out product is last");
    }
  }

  @Test
  void noProductAppearsTwiceAndNoneIsLost() {
    var rng = new Random(2026);
    for (int round = 0; round < 60; round++) {
      var ranking = new ArrayList<RankedPartner>();
      var items = new ArrayList<Item>();
      int partners = 1 + rng.nextInt(45);
      for (int p = 1; p <= partners; p++) {
        if (rng.nextInt(10) > 0) ranking.add(ranked(p, PartnerTier.values()[rng.nextInt(4)]));
        for (int n = 1, count = rng.nextInt(8); n <= count; n++)
          items.add(rng.nextInt(4) == 0 ? soldOut(p * 100 + n) : item(p * 100 + n));
      }
      Collections.shuffle(ranking, rng);
      long day = rng.nextInt(2000), seed = rng.nextInt(Integer.MAX_VALUE);
      var out = RandomProducts.order(items, ranking, day, seed);
      assertEquals(items.size(), out.size(), "round " + round);
      assertEquals(items.stream().map(Item::productId).collect(java.util.stream.Collectors.toSet()),
          new HashSet<>(out), "round " + round);
      var stockEnds = out.size();
      var soldOutIds = new HashSet<UUID>();
      for (var i : items) if (i.outOfStock()) soldOutIds.add(i.productId());
      for (int i = 0; i < out.size(); i++) if (soldOutIds.contains(out.get(i))) { stockEnds = i; break; }
      for (int i = stockEnds; i < out.size(); i++)
        assertTrue(soldOutIds.contains(out.get(i)), "in stock before out of stock, round " + round);
    }
  }

  @Test
  void theSameSeedGivesTheSameListWhateverOrderTheProductsArriveIn() {
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.SILVER), ranked(3, PartnerTier.REGULAR));
    var items = new ArrayList<Item>();
    for (int p = 1; p <= 3; p++) items.addAll(products(p, 30));
    items.add(soldOut(399));
    var expected = order(5, 42, partners, items);
    var rng = new Random(1);
    for (int i = 0; i < 20; i++) {
      var arrival = new ArrayList<>(items);
      Collections.shuffle(arrival, rng);
      assertEquals(expected, order(5, 42, partners, arrival));
    }
  }

  @Test
  void differentSeedsGiveDifferentListsButTheSameFeaturedPlaces() {
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.SILVER), ranked(3, PartnerTier.REGULAR));
    var items = new ArrayList<Item>();
    for (int p = 1; p <= 3; p++) items.addAll(products(p, 30));
    var lists = new HashSet<List<Integer>>();
    var featured = featuredOf(order(5, 0, partners, items));
    for (long seed = 0; seed < 50; seed++) {
      var out = order(5, seed, partners, items);
      lists.add(out);
      assertEquals(featured, featuredOf(out), "the 20 places do not depend on the seed");
    }
    assertEquals(50, lists.size(), "every seed gives its own list");
    assertNotEquals(order(5, 7, partners, items).subList(PLACES, 90), order(5, 8, partners, items).subList(PLACES, 90));
    assertNotEquals(order(5, 7, partners, items), order(6, 7, partners, items), "a new day turns the featured places");
  }

  @Test
  void pagesOfAnySizeFollowOneAnotherAndTheirUnionIsTheWholeList() {
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.BRONZE), ranked(3, PartnerTier.REGULAR));
    var items = new ArrayList<Item>();
    for (int p = 1; p <= 3; p++) items.addAll(products(p, 17));
    items.add(soldOut(398));
    var whole = order(9, 123456, partners, items);
    for (int size : new int[] {1, 7, 20, 50}) {
      var paged = new ArrayList<Integer>();
      for (int from = 0; from < whole.size(); from += size) {
        var shuffledArrival = new ArrayList<>(items);
        Collections.shuffle(shuffledArrival, new Random(from)); // every request reads the rows in its own order
        var again = order(9, 123456, partners, shuffledArrival);
        paged.addAll(again.subList(from, Math.min(from + size, again.size())));
      }
      assertEquals(whole, paged, "page size " + size);
    }
    assertEquals(52, new HashSet<>(whole).size());
  }

  @Test
  void noProductIsFavouredByTheShuffle() {
    int products = 10, seeds = 2000;
    var items = new ArrayList<Item>();
    for (int n = 1; n <= products; n++) items.add(item(100 + n));
    var first = new int[products + 1];
    var positions = new long[products + 1];
    for (long seed = 0; seed < seeds; seed++) {
      var out = order(0, seed, List.of(), items);
      for (int i = 0; i < out.size(); i++) {
        int n = out.get(i) - 100;
        positions[n] += i;
        if (i == 0) first[n]++;
      }
    }
    int minFirst = Integer.MAX_VALUE, maxFirst = 0;
    double minMean = Double.MAX_VALUE, maxMean = 0;
    for (int n = 1; n <= products; n++) {
      minFirst = Math.min(minFirst, first[n]);
      maxFirst = Math.max(maxFirst, first[n]);
      double mean = positions[n] / (double) seeds;
      minMean = Math.min(minMean, mean);
      maxMean = Math.max(maxMean, mean);
      assertTrue(first[n] >= 140 && first[n] <= 260, "product " + n + " was first " + first[n] + " times of " + seeds);
      assertTrue(Math.abs(mean - 4.5) <= 0.35, "product " + n + " has mean position " + mean);
    }
    // Observed with the SplitMix64 key: first 185..213 of 2000 (expected 200), mean position 4.372..4.644 (middle 4.5).
    // Bounds as in PartnerShuffleTest: 4.5 standard deviations around the expected 200 first places (sigma near 13.4).
    // The run is deterministic: fixed seeds, fixed ids.
    assertTrue(minFirst >= 140 && maxFirst <= 260 && minMean > 4.15 && maxMean < 4.85, minFirst + " " + maxFirst);
  }

  @Test
  void theMixingIsTheSplitMix64OfTheStoresListAndAFixedSeedGivesAFixedOrder() {
    // The same reference values as PartnerShuffleTest: the two lists mix the seed in the same way.
    assertEquals(0xE220A8397B1DCDAFL, RandomProducts.mix(0));
    assertEquals(0x6E789E6AA1B965F4L, RandomProducts.mix(0x9E3779B97F4A7C15L), "the second output");
    var items = new ArrayList<Item>();
    for (int n = 1; n <= 6; n++) items.add(item(100 + n));
    assertEquals(EXPECTED_ORDER, order(0, 20261214, List.of(), items).stream().map(c -> c - 100).toList());
    assertEquals(2147483647L, RandomProducts.MAX_SEED);
  }

  /** Product numbers in the order seed 20261214 gives; written down once, so a changed mixing function fails. */
  private static final List<Integer> EXPECTED_ORDER = List.of(3, 4, 2, 5, 1, 6);

  /** Codes first..last. */
  private static final class IntRange {
    static List<Integer> of(int first, int last) {
      var all = new ArrayList<Integer>();
      for (int c = first; c <= last; c++) all.add(c);
      return all;
    }
  }
}
