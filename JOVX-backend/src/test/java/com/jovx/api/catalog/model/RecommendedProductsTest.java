package com.jovx.api.catalog.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.model.RecommendedProducts.Item;
import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import java.time.Instant;
import java.util.*;
import org.junit.jupiter.api.Test;

/** The Store's recommended order (owner decisions 2026-12-07): priority, turns, variety and stable pages. */
class RecommendedProductsTest {
  static final Instant NEWEST = Instant.parse("2026-12-01T00:00:00Z");

  static UUID id(int kind, int n) {
    return UUID.fromString(String.format("00000000-0000-4000-8%03d-%012d", kind, n));
  }

  static UUID partner(int n) { return id(1, n); }
  static UUID category(int n) { return id(2, n); }

  /** An in-stock product; a smaller number is a newer product. */
  static Item item(int product, int partner, int category) {
    return new Item(id(3, product), partner(partner), category(category), NEWEST.minusSeconds(product), false);
  }

  static Item soldOut(int product, int partner, int category) {
    return new Item(id(3, product), partner(partner), category(category), NEWEST.minusSeconds(product), true);
  }

  static RankedPartner homeGold(int n) { return new RankedPartner(partner(n), PartnerTier.GOLD, true); }
  static RankedPartner ranked(int n, PartnerTier tier) { return new RankedPartner(partner(n), tier, false); }

  static List<Integer> order(long day, List<RankedPartner> partners, Item... items) {
    return RecommendedProducts.order(List.of(items), partners, day).stream()
        .map(p -> Integer.parseInt(p.toString().substring(24))).toList();
  }

  @Test
  void todaysHomeGoldPartnersLeadThenOtherGoldSilverBronzeAndRegular() {
    var partners = List.of(homeGold(1), ranked(2, PartnerTier.GOLD), ranked(3, PartnerTier.SILVER),
        ranked(4, PartnerTier.BRONZE), ranked(5, PartnerTier.REGULAR));
    assertEquals(List.of(1, 2, 3, 4, 5),
        order(0, partners, item(5, 5, 5), item(4, 4, 4), item(3, 3, 3), item(2, 2, 2), item(1, 1, 1)),
        "whatever order the products arrive in");
  }

  @Test
  void aPartnerOutsideTodaysOrderCountsAsRegular() {
    var partners = List.of(ranked(1, PartnerTier.BRONZE), ranked(2, PartnerTier.REGULAR));
    assertEquals(List.of(1, 2, 3), order(0, partners, item(3, 9, 3), item(2, 2, 2), item(1, 1, 1)));
  }

  @Test
  void partnersOfAGroupGiveOneProductEachInTurn() {
    var partners = List.of(ranked(1, PartnerTier.SILVER), ranked(2, PartnerTier.SILVER));
    assertEquals(List.of(1, 3, 2, 4),
        order(0, partners, item(1, 1, 1), item(2, 1, 2), item(3, 2, 3), item(4, 2, 4)));
  }

  @Test
  void aPartnerGivesFourProductsBeforeEveryOtherPartnerHadItsShare() {
    var partners = List.of(homeGold(1), ranked(2, PartnerTier.REGULAR));
    assertEquals(List.of(1, 2, 3, 4, 11, 12, 5, 6),
        order(0, partners, item(1, 1, 1), item(2, 1, 1), item(3, 1, 1), item(4, 1, 1), item(5, 1, 1), item(6, 1, 1),
            item(11, 2, 2), item(12, 2, 2)),
        "the gold partner's fifth product waits for the regular partner's first ones");
    assertEquals(4, RecommendedProducts.FIRST_PASS_PER_PARTNER);
  }

  @Test
  void theSecondPassKeepsTheGroupPriority() {
    var partners = List.of(homeGold(1), ranked(2, PartnerTier.SILVER));
    var items = new ArrayList<Item>();
    for (int i = 1; i <= 6; i++) items.add(item(i, 1, 1));
    for (int i = 11; i <= 15; i++) items.add(item(i, 2, 2));
    assertEquals(List.of(1, 2, 3, 4, 11, 12, 13, 14, 5, 6, 15), order(0, partners, items.toArray(Item[]::new)));
  }

  @Test
  void twoProductsOfTheSameCategoryDoNotFollowEachOtherWhileAnotherPartnerCanGoFirst() {
    var partners = List.of(ranked(1, PartnerTier.REGULAR), ranked(2, PartnerTier.REGULAR),
        ranked(3, PartnerTier.REGULAR));
    assertEquals(List.of(1, 3, 2), order(0, partners, item(1, 1, 1), item(2, 2, 1), item(3, 3, 2)),
        "the third partner's other category goes between the two of the same category");
    assertEquals(List.of(1, 2, 3), order(0, partners, item(1, 1, 1), item(2, 2, 1), item(3, 3, 1)),
        "nothing else to offer: the line is kept");
  }

  @Test
  void aPartnersOwnProductsAlternateBetweenItsCategoriesNewestFirst() {
    var partners = List.of(homeGold(1));
    assertEquals(List.of(1, 3, 2), order(0, partners, item(2, 1, 1), item(3, 1, 2), item(1, 1, 1)));
  }

  @Test
  void whatIsOutOfStockComesAfterEverythingInStock() {
    var partners = List.of(homeGold(1), ranked(2, PartnerTier.REGULAR));
    assertEquals(List.of(2, 3, 1, 4),
        order(0, partners, soldOut(1, 1, 1), item(2, 1, 1), item(3, 2, 2), soldOut(4, 2, 2)),
        "even a gold partner's sold-out product waits");
  }

  @Test
  void regularPartnersAndAPartnersProductsTakeDailyTurns() {
    var regular = List.of(ranked(1, PartnerTier.REGULAR), ranked(2, PartnerTier.REGULAR),
        ranked(3, PartnerTier.REGULAR));
    Item[] one = {item(1, 1, 1), item(2, 2, 2), item(3, 3, 3)};
    assertEquals(List.of(1, 2, 3), order(0, regular, one));
    assertEquals(List.of(2, 3, 1), order(1, regular, one), "one place per day");
    assertEquals(List.of(3, 1, 2), order(2, regular, one));
    assertEquals(List.of(1, 2, 3), order(3, regular, one), "and back to the start");

    var gold = List.of(homeGold(1));
    Item[] three = {item(1, 1, 1), item(2, 1, 1), item(3, 1, 1)};
    assertEquals(List.of(1, 2, 3), order(0, gold, three));
    assertEquals(List.of(2, 3, 1), order(1, gold, three), "another product of the partner leads the next day");
  }

  @Test
  void theOrderIsTheSameAllDayAndEveryProductAppearsOnce() {
    var partners = new ArrayList<RankedPartner>();
    partners.add(homeGold(1));
    partners.add(ranked(2, PartnerTier.GOLD));
    partners.add(ranked(3, PartnerTier.SILVER));
    partners.add(ranked(4, PartnerTier.BRONZE));
    for (int p = 5; p <= 9; p++) partners.add(ranked(p, PartnerTier.REGULAR));
    var items = new ArrayList<Item>();
    var random = new Random(7);
    for (int i = 1; i <= 200; i++) {
      int partner = 1 + random.nextInt(11); // partners 10 and 11 are outside today's order
      var item = item(i, partner, 1 + random.nextInt(4));
      items.add(random.nextInt(5) == 0 ? new Item(item.productId(), item.partnerId(), item.categoryId(), item.createdAt(), true) : item);
    }
    for (long day : new long[] {0, 1, 20_794, -3}) {
      var first = RecommendedProducts.order(items, partners, day);
      var shuffled = new ArrayList<>(items);
      Collections.shuffle(shuffled, new Random(day));
      assertEquals(first, RecommendedProducts.order(shuffled, partners, day), "day " + day + ": the same list however the rows arrive");
      assertEquals(200, first.size());
      assertEquals(200, new HashSet<>(first).size(), "no product twice, none missing");
      var pages = new ArrayList<UUID>();
      for (int from = 0; from < first.size(); from += 20) pages.addAll(first.subList(from, Math.min(from + 20, first.size())));
      assertEquals(first, pages, "pages of 20 follow one another");
      var inStock = new HashSet<UUID>();
      for (var i : items) if (!i.outOfStock()) inStock.add(i.productId());
      assertEquals(inStock, new HashSet<>(first.subList(0, inStock.size())), "everything in stock first");
    }
  }

  @Test
  void nothingToRankIsAnEmptyList() {
    assertTrue(RecommendedProducts.order(List.of(), List.of(homeGold(1)), 5).isEmpty());
  }
}
