package com.jovx.api.catalog.model;

import static com.jovx.api.catalog.model.TopDiscounts.SLOTS;
import static com.jovx.api.catalog.model.TopDiscounts.TOP_SLOTS;
import static com.jovx.api.catalog.model.TopDiscounts.TURN_SLOTS;
import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.model.TopDiscounts.Offer;
import java.math.BigDecimal;
import java.math.BigInteger;
import java.util.*;
import org.junit.jupiter.api.Test;

/** The rules of owner decision 2026-12-14. Counts come from TOP_SLOTS and TURN_SLOTS, so a new split needs no rewrite. */
class TopDiscountsTest {
  /** Readable ids: the number is the last block, so the text order is the numeric order. */
  static UUID id(int kind, int n) {
    return UUID.fromString(String.format("00000000-0000-4000-8%03d-%012d", kind, n));
  }

  static UUID partner(int n) { return id(1, n); }

  /** A product priced 1,000 with the given percent off. */
  static Offer offer(int product, int partner, int percent) {
    return new Offer(id(3, product), partner(partner), 1000, 1000 - percent * 10L);
  }

  static List<Integer> products(List<Offer> picks) {
    return picks.stream().map(o -> Integer.parseInt(o.productId().toString().substring(24))).toList();
  }

  static List<Integer> partners(List<Offer> picks) {
    return picks.stream().map(o -> Integer.parseInt(o.partnerId().toString().substring(24))).toList();
  }

  static List<Offer> select(long day, Offer... offers) {
    return TopDiscounts.select(List.of(List.of(offers)), day);
  }

  /** Partners first..last with one product each (the product number is the partner number); the lower the number the bigger the discount. */
  static List<Offer> ladder(int first, int last) {
    var offers = new ArrayList<Offer>();
    for (int n = first; n <= last; n++) offers.add(offer(n, n, 95 - n));
    return offers;
  }

  /** The turn places of a day, written out again: {@code places} partners of the ring from floorMod(day * places, n), wrapping. */
  static List<Integer> turnWindow(List<Integer> ring, int places, long day) {
    int n = ring.size();
    var window = new ArrayList<Integer>();
    for (int i = 0; i < Math.min(places, n); i++) window.add(ring.get((int) Math.floorMod(day * places + i, (long) n)));
    return window;
  }

  @Test
  void biggestIsThePercentThenTheLargerSavingThenTheId() {
    var half = new Offer(id(3, 1), partner(1), 1000, 500);
    var halfOfMore = new Offer(id(3, 2), partner(2), 4000, 2000);
    var sameAsHalf = new Offer(id(3, 0), partner(3), 1000, 500);
    var bigAmountSmallShare = new Offer(id(3, 4), partner(4), 1_000_000, 600_000);
    var sorted = new ArrayList<>(List.of(half, bigAmountSmallShare, halfOfMore, sameAsHalf));
    sorted.sort(TopDiscounts.BIGGEST_FIRST);
    assertEquals(List.of(halfOfMore, sameAsHalf, half, bigAmountSmallShare), sorted,
        "50% beats 40% whatever the amount; 2,000 saved beats 500; then the smaller id");
  }

  @Test
  void percentsAreComparedExactlyEvenForTheLargestPrices() {
    long max = 1_000_000_000_000L;
    var a = new Offer(id(3, 1), partner(1), max, max / 2 - 1);
    var b = new Offer(id(3, 2), partner(2), max - 1, (max - 1) / 2);
    assertTrue(TopDiscounts.BIGGEST_FIRST.compare(a, b) < 0, "both save a hair more than half; a's share is the larger by 5 parts in 10^13");
  }

  @Test
  void theShownPercentIsRoundedDownAndTheFloorUsesTheExactValue() {
    assertEquals(17, TopDiscounts.percent(1000, 825));
    assertEquals(17, TopDiscounts.percent(1000, 821), "17.9% shows as 17");
    assertEquals(17, TopDiscounts.percent(1000, 826));
    assertEquals(4, TopDiscounts.percent(1000, 954));
    assertFalse(TopDiscounts.reachesFloor(1000, 954, new BigDecimal("5")), "4.6% does not reach the 5% floor");
    assertTrue(TopDiscounts.reachesFloor(1000, 950, new BigDecimal("5")));
    assertTrue(TopDiscounts.reachesFloor(1000, 925, new BigDecimal("7.5")));
    assertFalse(TopDiscounts.reachesFloor(1000, 926, new BigDecimal("7.5")));
  }

  @Test
  void theSlotsAreTheFixedAndTheTurnPlaces() {
    assertEquals(TOP_SLOTS + TURN_SLOTS, SLOTS);
    assertTrue(TOP_SLOTS >= 1 && TURN_SLOTS >= 1);
  }

  @Test
  void eachPartnerAppearsWithOneProductAndItIsItsBestOne() {
    var offers = new ArrayList<>(ladder(1, SLOTS + 4));
    offers.add(offer(101, 5, 10)); // partner 5 has weaker products too
    offers.add(offer(102, 5, 99)); // ... and a stronger one: this is its best
    for (long day = 0; day < 20; day++) {
      var picks = TopDiscounts.select(List.of(offers), day);
      assertEquals(SLOTS, picks.size());
      assertEquals(SLOTS, picks.stream().map(Offer::partnerId).distinct().count(), "one product per partner");
      assertTrue(products(picks).contains(102), "partner 5 shows its 99%");
      assertFalse(products(picks).contains(5) || products(picks).contains(101), "never its weaker products");
    }
    assertEquals(List.of(102), products(select(0, offer(101, 5, 10), offer(102, 5, 99), offer(5, 5, 50))));
  }

  @Test
  void theBiggestPartnersAreInTheListEveryDayAndNobodyAppearsTwice() {
    var offers = ladder(1, TOP_SLOTS + TURN_SLOTS * 4 + 3);
    for (long day = 0; day < 30; day++) {
      var shown = partners(TopDiscounts.select(List.of(offers), day));
      assertEquals(SLOTS, shown.size(), "day " + day);
      assertEquals(SLOTS, new HashSet<>(shown).size(), "no partner twice, day " + day);
      for (int top = 1; top <= TOP_SLOTS; top++) assertTrue(shown.contains(top), "partner " + top + " on day " + day);
    }
  }

  @Test
  void aMultipleOfTheTurnPlacesShowsEveryRemainingPartnerExactlyOneDayInFour() {
    int remaining = TURN_SLOTS * 4;
    var offers = ladder(1, TOP_SLOTS + remaining);
    var byDay = new ArrayList<Set<Integer>>();
    for (long day = 0; day < 28; day++) {
      var shown = partners(TopDiscounts.select(List.of(offers), day));
      assertEquals(SLOTS, new HashSet<>(shown).size(), "no partner twice, day " + day);
      var turn = new TreeSet<>(shown);
      for (int top = 1; top <= TOP_SLOTS; top++) turn.remove(top);
      assertEquals(TURN_SLOTS, turn.size(), "day " + day);
      byDay.add(turn);
    }
    for (int from = 0; from + 4 <= byDay.size(); from++) {
      var counts = new TreeMap<Integer, Integer>();
      for (int d = from; d < from + 4; d++) byDay.get(d).forEach(p -> counts.merge(p, 1, Integer::sum));
      assertEquals(remaining, counts.size(), "every remaining partner had a turn in the four days from " + from);
      assertTrue(counts.values().stream().allMatch(c -> c == 1), "each exactly once: " + counts);
    }
    var overall = new TreeMap<Integer, Integer>();
    byDay.forEach(day -> day.forEach(p -> overall.merge(p, 1, Integer::sum)));
    assertTrue(overall.values().stream().allMatch(c -> c == 28 * TURN_SLOTS / remaining), "28 days, 7 turns each: " + overall);
  }

  @Test
  void aRingThatIsNotAMultipleOfTheTurnPlacesWrapsAndStaysFairOverTheCycle() {
    int remaining = TURN_SLOTS + TURN_SLOTS / 2; // 6 with the current split
    int cycle = remaining / BigInteger.valueOf(remaining).gcd(BigInteger.valueOf(TURN_SLOTS)).intValue(); // 3 days
    int each = TURN_SLOTS * cycle / remaining; // 2 turns each
    var offers = ladder(1, TOP_SLOTS + remaining);
    var ring = new ArrayList<Integer>();
    for (int n = TOP_SLOTS + 1; n <= TOP_SLOTS + remaining; n++) ring.add(n);

    for (long start : new long[] {0, 7, 1_000, -5}) {
      var counts = new TreeMap<Integer, Integer>();
      for (long day = start; day < start + cycle; day++) {
        var shown = partners(TopDiscounts.select(List.of(offers), day));
        var turn = new ArrayList<>(shown.stream().filter(p -> p > TOP_SLOTS).toList());
        assertEquals(TURN_SLOTS, turn.size(), "day " + day);
        turn.sort(null);
        var expected = new ArrayList<>(turnWindow(ring, TURN_SLOTS, day));
        expected.sort(null);
        assertEquals(expected, turn, "the window of day " + day + " wraps round the ring");
        turn.forEach(p -> counts.merge(p, 1, Integer::sum));
      }
      assertEquals(remaining, counts.size(), "everybody had a turn, from day " + start);
      assertTrue(counts.values().stream().allMatch(c -> c == each), "each " + each + " times: " + counts);
    }
  }

  @Test
  void everyRemainingPartnerGetsTheSameNumberOfTurnsWhateverTheRingSize() {
    for (int size = 1; size <= 20; size++) {
      final int n = size;
      var offers = ladder(1, TOP_SLOTS + n);
      for (long start : new long[] {0, 13, -7}) {
        var counts = new TreeMap<Integer, Integer>();
        for (long day = start; day < start + n; day++) {
          var turn = partners(TopDiscounts.select(List.of(offers), day)).stream().filter(p -> p > TOP_SLOTS).toList();
          assertEquals(Math.min(TURN_SLOTS, n), turn.size(), "n=" + n + " day " + day);
          turn.forEach(p -> counts.merge(p, 1, Integer::sum));
        }
        assertEquals(n, counts.size(), "n=" + n + ": nobody is left out, from day " + start);
        assertTrue(counts.values().stream().allMatch(c -> c == Math.min(TURN_SLOTS, n)), "n=" + n + " " + counts);
      }
    }
  }

  @Test
  void aLaterPoolThatFillsFewerTurnPlacesStillTilesItsRingAndLeavesNobodyOut() {
    for (int cityTurns = 1; cityTurns < TURN_SLOTS; cityTurns++) {
      int places = TURN_SLOTS - cityTurns; // the turn places left for the other cities
      var city = new ArrayList<Offer>();
      for (int i = 0; i < TOP_SLOTS + cityTurns; i++) city.add(offer(50 + i, 50 + i, 6 + i)); // weak: fixed places, then the city's turns
      for (int n : new int[] {places, TURN_SLOTS + places, 4, 6, 7, 8, 9, 12}) {
        var elsewhere = ladder(1, n);
        for (long start : new long[] {0, 5, -3}) {
          var counts = new TreeMap<Integer, Integer>();
          for (long day = start; day < start + n; day++) {
            var shown = partners(TopDiscounts.select(List.of(city, elsewhere), day));
            assertEquals(shown.size(), new HashSet<>(shown).size(), "no partner twice");
            assertEquals(city.size(), shown.stream().filter(p -> p >= 50).count(), "all the city's partners stay");
            var other = shown.stream().filter(p -> p < 50).toList();
            assertEquals(Math.min(places, n), other.size(), "cityTurns=" + cityTurns + " n=" + n + " day " + day);
            other.forEach(p -> counts.merge(p, 1, Integer::sum));
          }
          assertEquals(n, counts.size(), "cityTurns=" + cityTurns + " n=" + n + ": nobody is left out " + counts);
          assertTrue(counts.values().stream().allMatch(c -> c == Math.min(places, n)),
              "cityTurns=" + cityTurns + " n=" + n + " from day " + start + ": " + counts);
        }
      }
    }
  }

  @Test
  void withFewerPartnersThanPlacesEveryoneAppearsEveryDay() {
    for (int count : new int[] {1, TOP_SLOTS, TOP_SLOTS + 1, SLOTS - 1, SLOTS}) {
      var offers = ladder(1, count);
      for (long day = -3; day < 12; day++) {
        var shown = partners(TopDiscounts.select(List.of(offers), day));
        assertEquals(new TreeSet<>(partners(offers)), new TreeSet<>(shown), count + " partners, day " + day);
        assertEquals(count, shown.size());
      }
    }
    assertEquals(List.of(), select(5), "no offers: an empty list");
  }

  @Test
  void theListIsShownFromTheBiggestDiscountToTheSmallestFixedAndTurnPlacesMixed() {
    var offers = ladder(1, TOP_SLOTS + TURN_SLOTS * 3);
    for (long day = 0; day < 12; day++) {
      var picks = TopDiscounts.select(List.of(offers), day);
      var sorted = new ArrayList<>(picks);
      sorted.sort(TopDiscounts.BIGGEST_FIRST);
      assertEquals(sorted, picks, "day " + day);
    }
    // across pools a fixed place can hold a weaker discount than a turn place; the display order ignores the kind of place
    var city = List.of(offer(1, 1, 10)); // one weak partner of the city: a fixed place
    var elsewhere = ladder(2, 2 + TOP_SLOTS + TURN_SLOTS * 2);
    var shown = TopDiscounts.select(List.of(city, elsewhere), 0);
    assertEquals(SLOTS, shown.size());
    assertEquals(1, partners(shown).getLast(), "the weakest discount is last although it is a fixed place");
  }

  @Test
  void tiesAreBrokenByTheLargerSavingThenTheProductId() {
    // all 50%: the larger price saves more; the two equal ones go by product id
    var small = new Offer(id(3, 1), partner(1), 1000, 500);
    var big = new Offer(id(3, 2), partner(2), 8000, 4000);
    var equalLowId = new Offer(id(3, 3), partner(3), 2000, 1000);
    var equalHighId = new Offer(id(3, 4), partner(4), 2000, 1000);
    var shown = TopDiscounts.select(List.of(List.of(equalHighId, small, equalLowId, big)), 0);
    assertEquals(List.of(2, 3, 4, 1), products(shown));
  }

  @Test
  void theSameDayGivesTheSameListWhateverOrderTheOffersArriveIn() {
    var offers = ladder(1, SLOTS + 9);
    var random = new Random(20261214);
    for (long day : new long[] {0, 3, 20_800}) {
      var expected = TopDiscounts.select(List.of(offers), day);
      for (int i = 0; i < 20; i++) {
        var shuffled = new ArrayList<>(offers);
        Collections.shuffle(shuffled, random);
        assertEquals(expected, TopDiscounts.select(List.of(shuffled), day));
      }
      assertEquals(expected, TopDiscounts.select(List.of(offers), day), "asked twice");
    }
    assertNotEquals(TopDiscounts.select(List.of(offers), 0), TopDiscounts.select(List.of(offers), 1), "the next day turns");
  }

  @Test
  void aCityWithMoreThanTheFixedPlacesFillsThemThenTakesOneTurnPlaceAndTheRestComesFromElsewhere() {
    int cityPartners = TOP_SLOTS + 1; // 5 with the current split
    var city = new ArrayList<Offer>();
    for (int i = 0; i < cityPartners; i++) city.add(offer(50 + i, 50 + i, 6 + i)); // weak discounts
    var elsewhere = ladder(1, 2 * TURN_SLOTS + 2); // much stronger discounts
    var ringIds = new ArrayList<Integer>(); // elsewhere has no fixed place: all of them are in the ring
    for (int n = 1; n <= 2 * TURN_SLOTS + 2; n++) ringIds.add(n);
    int cityTurnPlaces = cityPartners - TOP_SLOTS; // 1: the city partner left after the fixed places

    for (long day = 0; day < 20; day++) {
      var shown = partners(TopDiscounts.select(List.of(city, elsewhere), day));
      var fromCity = shown.stream().filter(p -> p >= 50).toList();
      var fromElsewhere = shown.stream().filter(p -> p < 50).sorted().toList();
      assertEquals(cityPartners, fromCity.size(), "TOP_SLOTS fixed + 1 turn from the city, day " + day);
      assertEquals(TURN_SLOTS - cityTurnPlaces, fromElsewhere.size(), "the other turn places come from elsewhere");
      assertEquals(SLOTS, shown.size());
      var expected = new ArrayList<>(turnWindow(ringIds, TURN_SLOTS - cityTurnPlaces, day));
      expected.sort(null);
      assertEquals(expected, fromElsewhere, "elsewhere's strongest partners get no fixed place when the city fills them, day " + day);
    }
  }

  @Test
  void aSmallCityFillsOnlyItsOwnFixedPlacesAndElsewhereBestPartnersTakeTheFixedPlacesLeft() {
    int cityPartners = TOP_SLOTS / 2; // 2 with the current split
    var city = new ArrayList<Offer>();
    for (int i = 0; i < cityPartners; i++) city.add(offer(50 + i, 50 + i, 6 + i)); // weak discounts
    var elsewhere = ladder(1, TOP_SLOTS + TURN_SLOTS * 3);
    int fixedFromElsewhere = TOP_SLOTS - cityPartners;
    var ring = new ArrayList<Integer>();
    for (int n = fixedFromElsewhere + 1; n <= TOP_SLOTS + TURN_SLOTS * 3; n++) ring.add(n);

    for (long day = 0; day < 20; day++) {
      var shown = partners(TopDiscounts.select(List.of(city, elsewhere), day));
      assertEquals(SLOTS, shown.size());
      for (int n = 0; n < cityPartners; n++) assertTrue(shown.contains(50 + n), "city partner " + n);
      for (int n = 1; n <= fixedFromElsewhere; n++) assertTrue(shown.contains(n), "elsewhere's best " + n + " on day " + day);
      var turn = new ArrayList<>(shown.stream().filter(p -> p < 50 && p > fixedFromElsewhere).sorted().toList());
      var expected = new ArrayList<>(turnWindow(ring, TURN_SLOTS, day));
      expected.sort(null);
      assertEquals(expected, turn, "all the turn places go to elsewhere's remaining partners, day " + day);
    }
  }

  @Test
  void aPartnerInBothPoolsIsUsedOnceWithItsCityProduct() {
    var city = List.of(offer(1, 1, 10), offer(2, 2, 12));
    var elsewhere = List.of(offer(10, 1, 90), offer(11, 3, 50), offer(12, 4, 40));
    for (long day = 0; day < 4; day++) {
      var shown = TopDiscounts.select(List.of(city, elsewhere), day);
      assertEquals(List.of(3, 4, 2, 1), partners(shown), "partner 1 once, from the city pool, never its 90% elsewhere");
      assertEquals(List.of(11, 12, 2, 1), products(shown));
    }
  }

  @Test
  void anEmptyCityIsFilledWithTheUsualRulesFromEverywhereElse() {
    var elsewhere = ladder(1, SLOTS + 5);
    for (long day = 0; day < 6; day++)
      assertEquals(TopDiscounts.select(List.of(elsewhere), day), TopDiscounts.select(List.of(List.of(), elsewhere), day));
    assertEquals(List.of(), TopDiscounts.select(List.of(List.of(), List.of()), 0));
    assertEquals(List.of(), TopDiscounts.select(List.of(), 0));
  }

  @Test
  void anyMixOfOffersKeepsTheRulesOfTheList() {
    var random = new Random(20261214);
    for (int round = 0; round < 500; round++) {
      var pools = new ArrayList<List<Offer>>();
      int product = 0;
      int poolCount = 1 + random.nextInt(2);
      for (int pool = 0; pool < poolCount; pool++) {
        var offers = new ArrayList<Offer>();
        for (int i = random.nextInt(40); i > 0; i--) offers.add(offer(++product, 1 + random.nextInt(20), 5 + random.nextInt(60)));
        pools.add(offers);
      }
      long day = random.nextInt(1000) - 500;

      var picks = TopDiscounts.select(pools, day);

      var all = pools.stream().flatMap(List::stream).toList();
      long partnerCount = all.stream().map(Offer::partnerId).distinct().count();
      assertEquals(Math.min(SLOTS, partnerCount), picks.size(), "a place stays empty only when no partner is left");
      assertEquals(picks.size(), picks.stream().map(Offer::partnerId).distinct().count(), "one per partner");
      var sorted = new ArrayList<>(picks);
      sorted.sort(TopDiscounts.BIGGEST_FIRST);
      assertEquals(sorted, picks, "biggest discount first");
      if (pools.size() == 1) {
        for (var pick : picks) {
          var best = all.stream().filter(o -> o.partnerId().equals(pick.partnerId())).min(TopDiscounts.BIGGEST_FIRST).orElseThrow();
          assertEquals(best, pick, "a partner shows its biggest discount");
        }
        var strongest = all.stream().sorted(TopDiscounts.BIGGEST_FIRST).map(Offer::partnerId).distinct().limit(TOP_SLOTS).toList();
        assertTrue(picks.stream().map(Offer::partnerId).toList().containsAll(strongest), "the fixed places");
      }
      var shuffled = pools.stream().map(p -> { var copy = new ArrayList<>(p); Collections.shuffle(copy, random); return List.copyOf(copy); }).toList();
      assertEquals(picks, TopDiscounts.select(shuffled, day), "the arrival order never matters");
    }
  }
}
