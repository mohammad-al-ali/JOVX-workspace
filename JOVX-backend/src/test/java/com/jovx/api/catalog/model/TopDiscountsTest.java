package com.jovx.api.catalog.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.model.TopDiscounts.Offer;
import com.jovx.api.catalog.model.TopDiscounts.Pick;
import java.math.BigDecimal;
import java.util.*;
import java.util.function.Predicate;
import org.junit.jupiter.api.Test;

class TopDiscountsTest {
  static final Predicate<UUID> NOBODY = p -> false;

  /** Readable ids: the number is the last block, so the text order is the numeric order. */
  static UUID id(int kind, int n) {
    return UUID.fromString(String.format("00000000-0000-4000-8%03d-%012d", kind, n));
  }

  static UUID partner(int n) { return id(1, n); }
  static UUID category(int n) { return id(2, n); }

  /** A product priced 1,000 with the given percent off. */
  static Offer offer(int product, int partner, int category, int percent) {
    return new Offer(id(3, product), partner(partner), category(category), 1000, 1000 - percent * 10L);
  }

  static List<Integer> products(List<Pick> picks) {
    return picks.stream().map(p -> Integer.parseInt(p.offer().productId().toString().substring(24))).toList();
  }

  static List<Pick> select(long day, Offer... offers) {
    return TopDiscounts.select(List.of(List.of(offers)), NOBODY, day);
  }

  @Test
  void biggestIsThePercentThenTheLargerSavingThenTheId() {
    var half = new Offer(id(3, 1), partner(1), category(1), 1000, 500);
    var halfOfMore = new Offer(id(3, 2), partner(2), category(1), 4000, 2000);
    var sameAsHalf = new Offer(id(3, 0), partner(3), category(1), 1000, 500);
    var bigAmountSmallShare = new Offer(id(3, 4), partner(4), category(1), 1_000_000, 600_000);
    var sorted = new ArrayList<>(List.of(half, bigAmountSmallShare, halfOfMore, sameAsHalf));
    sorted.sort(TopDiscounts.BIGGEST_FIRST);
    assertEquals(List.of(halfOfMore, sameAsHalf, half, bigAmountSmallShare), sorted,
        "50% beats 40% whatever the amount; 2,000 saved beats 500; then the smaller id");
  }

  @Test
  void percentsAreComparedExactlyEvenForTheLargestPrices() {
    long max = 1_000_000_000_000L;
    var a = new Offer(id(3, 1), partner(1), category(1), max, max / 2 - 1);
    var b = new Offer(id(3, 2), partner(2), category(1), max - 1, (max - 1) / 2);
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
  void eightSlotsOneProductPerPartner() {
    var offers = new ArrayList<Offer>();
    for (int c = 1; c <= 12; c++) offers.add(offer(c, c, c, 10 + c));
    offers.add(offer(99, 12, 20, 50)); // a second, weaker-category product of partner 12
    var picks = TopDiscounts.select(List.of(offers), NOBODY, 0);
    assertEquals(TopDiscounts.SLOTS, picks.size());
    assertEquals(8, picks.stream().map(p -> p.offer().partnerId()).distinct().count());
    assertTrue(picks.stream().noneMatch(Pick::featured));
  }

  @Test
  void theFirstTwoSlotsAreTheBestProductsOfTheTwoStrongestCategories() {
    var picks = select(0,
        offer(1, 1, 1, 60), offer(2, 2, 1, 55), // category 1: only its best counts
        offer(3, 3, 2, 40), offer(4, 4, 3, 30), offer(5, 5, 4, 20));
    assertEquals(List.of(1, 3), products(picks).subList(0, 2), "55% loses to its own category's 60%");
  }

  @Test
  void aStrongestCategoryTakesItsNextPartnerWhenTheBestOneIsAlreadyShown() {
    var picks = select(0, offer(1, 1, 1, 60), offer(2, 1, 2, 50), offer(3, 2, 2, 45), offer(4, 3, 3, 48));
    assertEquals(List.of(1, 4), products(picks).subList(0, 2),
        "partner 1 is used, so category 2 offers 45% and category 3 wins the second slot with 48%");
  }

  @Test
  void theOtherCategoriesTakeDailyTurnsAndEveryoneGetsOne() {
    var offers = new ArrayList<Offer>();
    offers.add(offer(1, 1, 1, 90));
    offers.add(offer(2, 2, 2, 80));
    for (int c = 3; c <= 12; c++) offers.add(offer(c, c, c, 30)); // ten other categories for six slots
    var seen = new TreeSet<Integer>();
    for (long day = 0; day < 10; day++) {
      var shown = products(TopDiscounts.select(List.of(offers), NOBODY, day));
      assertEquals(List.of(1, 2), shown.subList(0, 2), "the strongest two do not rotate");
      int first = 3 + (int) day;
      var expected = new ArrayList<Integer>();
      for (int i = 0; i < 6; i++) expected.add(3 + (first - 3 + i) % 10);
      assertEquals(expected, shown.subList(2, 8), "day " + day);
      seen.addAll(shown.subList(2, 8));
    }
    assertEquals(10, seen.size(), "every category had a turn");
    assertEquals(select(3, offers.toArray(Offer[]::new)), select(3, offers.reversed().toArray(Offer[]::new)),
        "the same day gives the same order whatever order the offers arrive in");
    assertEquals(products(select(3, offers.toArray(Offer[]::new))), products(select(13, offers.toArray(Offer[]::new))));
  }

  @Test
  void noCategoryRepeatsUntilEveryCategoryWasUsedThenASecondRoundWithOtherPartners() {
    var picks = select(0,
        offer(1, 1, 1, 50), offer(2, 2, 1, 45), offer(3, 3, 1, 40),
        offer(4, 4, 2, 30), offer(5, 5, 2, 25),
        offer(6, 1, 2, 60)); // partner 1 again: it can only appear once
    assertEquals(List.of(6, 2, 3, 4, 5), products(picks),
        "round 1: 60% (category 2), then category 1 without partner 1; rounds 2 and 3: the partners left");
    assertEquals(5, picks.stream().map(p -> p.offer().partnerId()).distinct().count());
  }

  @Test
  void fewerOffersThanSlotsGiveAShorterListAndNoOffersAnEmptyOne() {
    assertEquals(List.of(1), products(select(5, offer(1, 1, 1, 10))));
    assertEquals(List.of(), select(5));
  }

  @Test
  void theCityComesFirstAndOtherCitiesOnlyFillWhatIsLeft() {
    var city = List.of(offer(1, 1, 1, 10), offer(2, 2, 2, 8));
    var elsewhere = new ArrayList<Offer>();
    elsewhere.add(offer(10, 1, 5, 90)); // partner 1 is already shown from the city
    elsewhere.add(offer(11, 11, 1, 70)); // category 1 is already shown: waits for the next round
    for (int c = 3; c <= 6; c++) elsewhere.add(offer(10 + c, 10 + c, c, 40 + c));
    var shown = products(TopDiscounts.select(List.of(city, elsewhere), NOBODY, 0));
    assertEquals(List.of(1, 2), shown.subList(0, 2), "weaker, but in the member's city");
    assertEquals(List.of(13, 14, 15, 16, 11), shown.subList(2, 7), "new categories first, then category 1 again");
    assertFalse(shown.contains(10));
  }

  @Test
  void anEmptyCityIsFilledWithTheUsualRulesFromEverywhereElse() {
    var elsewhere = List.of(offer(1, 1, 1, 20), offer(2, 2, 2, 60), offer(3, 3, 3, 40));
    assertEquals(products(TopDiscounts.select(List.of(elsewhere), NOBODY, 4)),
        products(TopDiscounts.select(List.of(List.of(), elsewhere), NOBODY, 4)));
    assertEquals(List.of(2, 3, 1), products(TopDiscounts.select(List.of(List.of(), elsewhere), NOBODY, 4)));
  }

  // ---- featured partners: no data yet (phase 3), the slot rules are already in place ----

  @Test
  void featuredPartnersTakeTheFirstThreeSlotsWithTheirBestOfferOrderedByPercent() {
    Predicate<UUID> featured = Set.of(partner(1), partner(2))::contains;
    var picks = TopDiscounts.select(List.of(List.of(
        offer(1, 1, 1, 10), offer(2, 1, 2, 12), offer(3, 2, 1, 30),
        offer(4, 4, 1, 80), offer(5, 5, 2, 70), offer(6, 6, 3, 60))), featured, 0);
    assertEquals(List.of(3, 2, 4, 5, 6), products(picks), "30% then 12%; the unused third slot joins the general ones");
    assertEquals(List.of(true, true, false, false, false), picks.stream().map(Pick::featured).toList());
  }

  @Test
  void moreThanThreeFeaturedPartnersTakeDailyTurnsAndTheRestCompeteAsEveryoneElse() {
    Predicate<UUID> featured = p -> p.toString().compareTo(partner(5).toString()) <= 0;
    var offers = new ArrayList<Offer>();
    for (int n = 1; n <= 5; n++) offers.add(offer(n, n, n, 10 + n));
    var inFeaturedSlots = new TreeSet<Integer>();
    for (long day = 0; day < 5; day++) {
      var picks = TopDiscounts.select(List.of(offers), featured, day);
      assertEquals(5, picks.size());
      var first = picks.subList(0, 3);
      assertTrue(first.stream().allMatch(Pick::featured));
      assertTrue(picks.subList(3, 5).stream().noneMatch(Pick::featured), "out of turn today: a general slot");
      var expected = new ArrayList<Integer>();
      for (int i = 0; i < 3; i++) expected.add(1 + (int) ((day + i) % 5));
      expected.sort(Comparator.reverseOrder());
      assertEquals(expected, products(first), "day " + day + ": three in turn, the higher percent first");
      inFeaturedSlots.addAll(products(first));
    }
    assertEquals(5, inFeaturedSlots.size());
  }

  @Test
  void aFeaturedPartnerOfAnotherCityOnlyTakesAFeaturedSlotTheCityLeftEmpty() {
    Predicate<UUID> featured = Set.of(partner(1), partner(9))::contains;
    var city = List.of(offer(1, 1, 1, 10), offer(2, 2, 2, 50));
    var elsewhere = List.of(offer(3, 9, 3, 90), offer(4, 4, 4, 80));
    var picks = TopDiscounts.select(List.of(city, elsewhere), featured, 0);
    assertEquals(List.of(1, 3, 2, 4), products(picks), "featured: the city's, then the other city's; then the general slots");
    assertEquals(List.of(true, true, false, false), picks.stream().map(Pick::featured).toList());
  }

  @Test
  void anyMixOfOffersKeepsTheRulesOfTheList() {
    var random = new Random(20261130);
    for (int round = 0; round < 500; round++) {
      var pools = new ArrayList<List<Offer>>();
      int product = 0;
      for (int pool = 0; pool < 1 + random.nextInt(2); pool++) {
        var offers = new ArrayList<Offer>();
        for (int i = random.nextInt(40); i > 0; i--)
          offers.add(offer(++product, 1 + random.nextInt(12), 1 + random.nextInt(6), 5 + random.nextInt(60)));
        pools.add(offers);
      }
      int featuredUpTo = random.nextInt(6);
      Predicate<UUID> featured = p -> p.toString().compareTo(partner(featuredUpTo).toString()) <= 0;
      long day = random.nextInt(1000) - 500;

      var picks = TopDiscounts.select(pools, featured, day);

      var all = pools.stream().flatMap(List::stream).toList();
      long partners = all.stream().map(Offer::partnerId).distinct().count();
      assertEquals(Math.min(TopDiscounts.SLOTS, partners), picks.size(), "a slot stays empty only when no partner is left");
      assertEquals(picks.size(), picks.stream().map(p -> p.offer().partnerId()).distinct().count(), "one per partner");
      assertTrue(picks.stream().filter(Pick::featured).count() <= TopDiscounts.FEATURED_SLOTS);
      for (int i = 0; i < picks.size(); i++) {
        var pick = picks.get(i);
        assertEquals(pick.featured(), featured.test(pick.offer().partnerId()) && i < TopDiscounts.FEATURED_SLOTS
            && picks.subList(0, i).stream().allMatch(Pick::featured), "featured picks are exactly the leading featured block");
      }
      var shuffled = pools.stream().map(p -> { var copy = new ArrayList<>(p); Collections.shuffle(copy, random); return List.copyOf(copy); }).toList();
      assertEquals(picks, TopDiscounts.select(shuffled, featured, day), "the arrival order never matters");
    }
  }
}
