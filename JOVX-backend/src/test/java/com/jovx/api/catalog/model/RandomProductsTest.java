package com.jovx.api.catalog.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.model.RecommendedProducts.Item;
import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import java.time.Instant;
import java.util.*;
import org.junit.jupiter.api.Test;

/**
 * The Store's "all" tab order, sort=RANDOM (owner decisions 2026-12-19): four random products of the gold
 * partners, then of silver, bronze and regular partners, then every other product in a random order; products in
 * stock before products out of stock.
 *
 * <p>A product is written as a code {@code partner * 100 + n}: product 203 is the third product of partner 2.
 */
class RandomProductsTest {
  static final Instant NEWEST = Instant.parse("2026-12-01T00:00:00Z");
  static final UUID CATEGORY = new UUID(2, 2);
  static final int PER = RandomProducts.PER_TIER;

  static UUID partner(int n) { return new UUID(1, n); }

  static UUID product(int code) { return new UUID(3, code); }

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

  static List<Integer> order(long seed, List<RankedPartner> partners, List<Item> items) {
    return codes(RandomProducts.order(items, partners, seed));
  }

  /** Partner 1 gold, 2 silver, 3 bronze, 4 regular (listed), 5 has no tier entry at all. */
  static final List<RankedPartner> TIERS = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.SILVER),
      ranked(3, PartnerTier.BRONZE), ranked(4, PartnerTier.REGULAR));

  /** Six products of each of the five partners, partner 5 unlisted. */
  static List<Item> everyone() {
    var items = new ArrayList<Item>();
    for (int p = 1; p <= 5; p++) items.addAll(products(p, 6));
    return items;
  }

  static int partnerOf(int code) { return code / 100; }

  @Test
  void theFrontIsFourOfGoldThenFourOfSilverThenBronzeThenRegularAndTheRestFollows() {
    var out = order(7, TIERS, everyone());

    assertEquals(30, out.size());
    for (int tier = 0; tier < 4; tier++)
      for (int k = 0; k < PER; k++) {
        int partner = partnerOf(out.get(tier * PER + k));
        // partner 5 has no tier entry, so it is regular like partner 4
        if (tier < 3) assertEquals(tier + 1, partner, "place " + (tier * PER + k));
        else assertTrue(partner == 4 || partner == 5, "place " + (tier * PER + k));
      }
    var rest = out.subList(4 * PER, out.size());
    assertEquals(14, rest.size());
    assertEquals(30, new HashSet<>(out).size(), "no product twice");
  }

  @Test
  void aPartnerWithNoTierEntryIsRegularAndSharesTheRegularDraw() {
    var items = new ArrayList<Item>(products(4, 1));
    items.addAll(products(5, 40));

    var front = order(3, TIERS, items).subList(0, PER);

    assertEquals(PER, front.size());
    assertTrue(front.stream().allMatch(c -> partnerOf(c) == 4 || partnerOf(c) == 5));
  }

  @Test
  void theDrawIsOverProductsSoAPartnerWithMoreProductsCanShowSeveral() {
    var items = new ArrayList<Item>(products(1, 1));
    items.addAll(products(2, 30));
    var tiers = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.GOLD));
    boolean someSeedShowsFourOfTheBigPartner = false;
    for (long seed = 0; seed < 50; seed++) {
      var front = order(seed, tiers, items).subList(0, PER);
      if (front.stream().filter(c -> partnerOf(c) == 2).count() == PER) someSeedShowsFourOfTheBigPartner = true;
    }
    assertTrue(someSeedShowsFourOfTheBigPartner, "a partner is not limited to one place");
  }

  @Test
  void aTierWithFewerThanFourGivesWhatItHasAndTheNextTierFollowsAtOnce() {
    var items = new ArrayList<Item>(products(1, 2));
    items.addAll(products(2, 0));
    items.addAll(products(3, 1));
    items.addAll(products(4, 9));

    var out = order(11, TIERS, items);

    assertEquals(List.of(1, 1, 3), out.subList(0, 3).stream().map(RandomProductsTest::partnerOf).toList());
    assertTrue(out.subList(3, 3 + PER).stream().allMatch(c -> partnerOf(c) == 4), "regular right after bronze");
    assertEquals(12, new HashSet<>(out).size());
  }

  @Test
  void aProductOutOfStockNeverTakesAFrontPlaceAndTheRestPutsItLast() {
    var items = new ArrayList<Item>();
    for (int n = 1; n <= 3; n++) items.add(soldOut(100 + n));
    items.add(item(104));
    items.addAll(products(2, 5));
    items.add(soldOut(206));

    for (long seed = 0; seed < 20; seed++) {
      var out = order(seed, TIERS, items);
      var front = out.subList(0, 1 + PER);   // one gold in stock, four silver
      assertFalse(front.contains(101) || front.contains(102) || front.contains(103) || front.contains(206),
          "seed " + seed);
      assertEquals(104, out.getFirst(), "the only gold product in stock is the gold front");
      assertEquals(List.of(101, 102, 103, 206).stream().sorted().toList(),
          out.subList(out.size() - 4, out.size()).stream().sorted().toList(), "sold out ones are the tail");
    }
  }

  @Test
  void noProductAppearsTwiceAndNoneIsLostWhateverTheMix() {
    for (long seed : new long[] {0, 1, 99, RandomProducts.MAX_SEED}) {
      var items = everyone();
      items.add(soldOut(150));
      items.add(soldOut(450));
      var out = order(seed, TIERS, items);
      assertEquals(items.size(), out.size());
      assertEquals(new HashSet<>(codes(items.stream().map(Item::productId).toList())), new HashSet<>(out));
    }
  }

  @Test
  void theSameSeedGivesTheSameListWhateverOrderTheProductsArriveIn() {
    var items = everyone();
    items.add(soldOut(150));
    var expected = order(12345, TIERS, items);
    var shuffled = new ArrayList<>(items);
    for (int k = 0; k < 5; k++) {
      Collections.shuffle(shuffled, new Random(k));
      assertEquals(expected, order(12345, TIERS, shuffled));
    }
    var reversedPartners = new ArrayList<>(TIERS);
    Collections.reverse(reversedPartners);
    assertEquals(expected, order(12345, reversedPartners, items), "nor on the order of the partners");
  }

  @Test
  void differentSeedsGiveDifferentFrontsAndDifferentRests() {
    var items = everyone();
    var fronts = new HashSet<List<Integer>>();
    var rests = new HashSet<List<Integer>>();
    for (long seed = 1; seed <= 20; seed++) {
      var out = order(seed, TIERS, items);
      fronts.add(out.subList(0, 4 * PER));
      rests.add(out.subList(4 * PER, out.size()));
    }
    assertTrue(fronts.size() >= 15, "the front changes with the seed: " + fronts.size());
    assertTrue(rests.size() >= 15, "the rest changes with the seed: " + rests.size());
    assertNotEquals(order(1, TIERS, items).subList(0, PER), order(2, TIERS, items).subList(0, PER));
  }

  @Test
  void pagesOfAnySizeFollowOneAnotherAndTheirUnionIsTheWholeList() {
    var whole = order(5, TIERS, everyone());
    for (int size : new int[] {1, 4, 7, 16, 20}) {
      var paged = new ArrayList<Integer>();
      for (int from = 0; from < whole.size(); from += size)
        paged.addAll(whole.subList(from, Math.min(whole.size(), from + size)));
      assertEquals(whole, paged);
    }
    assertEquals(whole, order(5, TIERS, everyone()), "asking again gives the same list");
  }

  @Test
  void noProductIsFavouredByTheShuffle() {
    int products = 10, seeds = 2000;
    var items = new ArrayList<Item>();
    for (int n = 1; n <= products; n++) items.add(item(100 + n));
    var first = new int[products + 1];
    var positions = new long[products + 1];
    for (long seed = 0; seed < seeds; seed++) {
      var out = order(seed, List.of(), items);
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
    assertEquals(EXPECTED_ORDER, order(20261214, List.of(), items).stream().map(c -> c - 100).toList());
    assertEquals(2147483647L, RandomProducts.MAX_SEED);
  }

  /** Product numbers in the order seed 20261214 gives; written down once, so a changed mixing function fails. */
  private static final List<Integer> EXPECTED_ORDER = List.of(3, 4, 2, 5, 1, 6);
}
