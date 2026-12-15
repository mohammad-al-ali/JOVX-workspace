package com.jovx.api.catalog.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.model.ProductsByPartner.Entry;
import com.jovx.api.catalog.model.ProductsByPartner.Section;
import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import java.time.Instant;
import java.util.*;
import java.util.function.LongFunction;
import org.junit.jupiter.api.Test;

/**
 * A category's products in sections, one per partner (owner decisions 2026-12-15). A product is written as a code
 * {@code partner * 100 + n}: product 203 is the third newest of partner 2.
 */
class ProductsByPartnerTest {
  static final Instant NEWEST = Instant.parse("2026-12-01T00:00:00Z");
  static final int SIX = ProductsByPartner.PRODUCTS_PER_SECTION;

  static UUID partner(int n) { return new UUID(1, n); }

  static UUID store(int partner, int n) { return new UUID(4, partner * 10L + n); }

  static UUID product(int code) { return new UUID(3, code); }

  /** An in-stock product of partner {@code code / 100} in its store 1; a smaller {@code code % 100} is newer. */
  static Entry entry(int code) {
    return new Entry(product(code), partner(code / 100), store(code / 100, 1), NEWEST.minusSeconds(code % 100), false);
  }

  static Entry soldOut(int code) {
    return new Entry(product(code), partner(code / 100), store(code / 100, 1), NEWEST.minusSeconds(code % 100), true);
  }

  static RankedPartner ranked(int n, PartnerTier tier) { return new RankedPartner(partner(n), tier, false); }

  static RankedPartner homeGold(int n) { return new RankedPartner(partner(n), PartnerTier.GOLD, true); }

  static List<Entry> products(int partner, int count) {
    var all = new ArrayList<Entry>();
    for (int i = 1; i <= count; i++) all.add(entry(partner * 100 + i));
    return all;
  }

  static List<Entry> concat(List<Entry> a, List<Entry> b) {
    var all = new ArrayList<>(a);
    all.addAll(b);
    return all;
  }

  static List<Integer> codes(List<UUID> ids) {
    return ids.stream().map(id -> (int) id.getLeastSignificantBits()).toList();
  }

  static List<Integer> partnerNumbers(List<Section> sections) {
    return sections.stream().map(s -> (int) s.partnerId().getLeastSignificantBits()).toList();
  }

  @Test
  void sectionsComeGoldThenSilverThenBronzeThenRegularEachInTheOrderOfToday() {
    var partners = List.of(ranked(7, PartnerTier.REGULAR), ranked(5, PartnerTier.BRONZE), ranked(3, PartnerTier.SILVER),
        ranked(9, PartnerTier.GOLD), homeGold(2), ranked(4, PartnerTier.SILVER), ranked(1, PartnerTier.BRONZE));
    var entries = new ArrayList<Entry>();
    for (int p : new int[] {7, 5, 3, 9, 2, 4, 1}) entries.add(entry(p * 100 + 1));
    Collections.reverse(entries);

    var sections = ProductsByPartner.sections(entries, partners, 0);

    // The groups are fixed whatever the list order is: today's Home gold partner (2) leads the other gold partner (9),
    // exactly as RecommendedProducts groups them; inside a tier the daily order is kept.
    assertEquals(List.of(2, 9, 3, 4, 5, 1, 7), partnerNumbers(sections));
    assertEquals(List.of(PartnerTier.GOLD, PartnerTier.GOLD, PartnerTier.SILVER, PartnerTier.SILVER,
        PartnerTier.BRONZE, PartnerTier.BRONZE, PartnerTier.REGULAR), sections.stream().map(Section::tier).toList());
  }

  @Test
  void aTodaysHomeGoldPartnerStillLeadsTheOtherGoldPartnersOfTheDailyOrder() {
    // The daily order lists today's Home gold partners first, so they lead the gold group.
    var partners = List.of(homeGold(4), homeGold(8), ranked(2, PartnerTier.GOLD));
    var sections = ProductsByPartner.sections(List.of(entry(201), entry(401), entry(801)), partners, 3);
    assertEquals(List.of(4, 8, 2), partnerNumbers(sections));
  }

  @Test
  void aPartnerWithoutAProductOfTheCategoryHasNoSectionAndAnUnknownPartnerIsRegular() {
    var partners = List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.SILVER), ranked(3, PartnerTier.REGULAR));
    var sections = ProductsByPartner.sections(List.of(entry(301), entry(901)), partners, 0);

    assertEquals(List.of(3, 9), partnerNumbers(sections), "partner 9 is not in today's order: regular, after partner 3");
    assertEquals(List.of(PartnerTier.REGULAR, PartnerTier.REGULAR), sections.stream().map(Section::tier).toList());
    assertEquals(List.of(), ProductsByPartner.sections(List.of(), partners, 0));
  }

  @Test
  void regularPartnersTakeDailyTurnsInTheSectionOrder() {
    var partners = List.of(ranked(1, PartnerTier.REGULAR), ranked(2, PartnerTier.REGULAR), ranked(3, PartnerTier.REGULAR));
    var entries = List.of(entry(101), entry(201), entry(301));
    assertEquals(List.of(1, 2, 3), partnerNumbers(ProductsByPartner.sections(entries, partners, 0)));
    assertEquals(List.of(2, 3, 1), partnerNumbers(ProductsByPartner.sections(entries, partners, 1)));
    assertEquals(List.of(3, 1, 2), partnerNumbers(ProductsByPartner.sections(entries, partners, 2)));
    assertEquals(List.of(1, 2, 3), partnerNumbers(ProductsByPartner.sections(entries, partners, 3)));
  }

  @Test
  void aSectionShowsTheNewestSixTodayAndTheNextSixTomorrow() {
    var partners = List.of(ranked(1, PartnerTier.GOLD));
    var entries = products(1, 14);

    assertEquals(List.of(101, 102, 103, 104, 105, 106), shown(entries, partners, 0));
    assertEquals(List.of(107, 108, 109, 110, 111, 112), shown(entries, partners, 1), "tomorrow the next six");
    assertEquals(List.of(101, 102, 103, 104, 113, 114), shown(entries, partners, 2),
        "the window wraps round and the shown ones keep the newest first order");
    assertEquals(14, ProductsByPartner.sections(entries, partners, 0).getFirst().productCount());
  }

  static List<Integer> shown(List<Entry> entries, List<RankedPartner> partners, long day) {
    return codes(ProductsByPartner.sections(entries, partners, day).getFirst().products());
  }

  @Test
  void everyProductOfALongListGetsItsTurnsAndAFixedWindowWouldBeCaught() {
    var partners = List.of(ranked(1, PartnerTier.GOLD));
    var entries = products(1, 14);
    LongFunction<List<Integer>> real = day -> shown(entries, partners, day);

    // 14 products and a step of 6: the ring is covered after 7 days, each product 3 times.
    var counts = new HashMap<Integer, Integer>();
    for (long day = 0; day < 7; day++) for (int c : real.apply(day)) counts.merge(c, 1, Integer::sum);
    for (int n = 1; n <= 14; n++) assertEquals(3, counts.get(100 + n), "product " + n + " in 7 days");
    assertEveryProductAppears(real, 14, 7);

    // Mutation check: the same assertion fails for an order that always shows the same six.
    LongFunction<List<Integer>> fixedWindow = day -> List.of(101, 102, 103, 104, 105, 106);
    var error = assertThrows(AssertionError.class, () -> assertEveryProductAppears(fixedWindow, 14, 7));
    assertTrue(error.getMessage().contains("never shown"), error.getMessage());
  }

  static void assertEveryProductAppears(LongFunction<List<Integer>> shownOfDay, int products, int days) {
    var seen = new HashSet<Integer>();
    for (long day = 0; day < days; day++) seen.addAll(shownOfDay.apply(day));
    for (int n = 1; n <= products; n++)
      assertTrue(seen.contains(100 + n), "product " + n + " was never shown in " + days + " days");
  }

  @Test
  void productsInStockComeBeforeProductsOutOfStockAndFillTheSixOnlyWhenThereAreFewerInStock() {
    var partners = List.of(ranked(1, PartnerTier.GOLD));
    // Four in stock (the newest two of them sorted among sold out ones by date), five sold out.
    var entries = List.of(entry(101), soldOut(102), entry(103), soldOut(104), entry(105), soldOut(106), entry(107),
        soldOut(108), soldOut(109));

    var day0 = shown(entries, partners, 0);
    assertEquals(List.of(101, 103, 105, 107, 102, 104), day0, "all four in stock, then the two newest sold out");
    assertEquals(List.of(101, 103, 105, 107, 106, 108), shown(entries, partners, 1), "the sold out ones take turns");
    assertEquals(List.of(101, 103, 105, 107, 102, 109), shown(entries, partners, 2));
    assertEquals(9, ProductsByPartner.sections(entries, partners, 0).getFirst().productCount(),
        "the count includes the sold out products");

    // Six in stock or more: nothing sold out is shown, however new.
    var many = concat(products(1, 7), List.of(soldOut(150)));
    for (long day = 0; day < 7; day++)
      assertFalse(shown(many, partners, day).contains(150), "day " + day);
  }

  @Test
  void aSectionOfOnlySoldOutProductsStillAppears() {
    var sections = ProductsByPartner.sections(List.of(soldOut(101), soldOut(102)),
        List.of(ranked(1, PartnerTier.GOLD)), 0);
    assertEquals(1, sections.size());
    assertEquals(List.of(101, 102), codes(sections.getFirst().products()));
  }

  @Test
  void aSectionNamesTheStoresOfThePartnerThatHaveProductsHereOnceEachAndSorted() {
    var entries = List.of(
        new Entry(product(101), partner(1), store(1, 2), NEWEST, false),
        new Entry(product(102), partner(1), store(1, 1), NEWEST, false),
        new Entry(product(103), partner(1), store(1, 2), NEWEST, true),
        new Entry(product(201), partner(2), store(2, 5), NEWEST, false));

    var sections = ProductsByPartner.sections(entries, List.of(ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.REGULAR)), 0);

    assertEquals(List.of(store(1, 1), store(1, 2)), sections.get(0).storeIds());
    assertEquals(List.of(store(2, 5)), sections.get(1).storeIds());
  }

  @Test
  void threePartnersOfACategoryWorkedExample() {
    // Gold G (8 products, one sold out), regular R (2 products), silver S (7 products in stock).
    var partners = List.of(ranked(3, PartnerTier.REGULAR), ranked(1, PartnerTier.GOLD), ranked(2, PartnerTier.SILVER));
    var entries = new ArrayList<Entry>();
    entries.addAll(products(1, 7));
    entries.add(soldOut(108));
    entries.addAll(products(2, 7));
    entries.addAll(products(3, 2));

    var sections = ProductsByPartner.sections(entries, partners, 0);

    assertEquals(List.of(1, 2, 3), partnerNumbers(sections));
    assertEquals(List.of(101, 102, 103, 104, 105, 106), codes(sections.get(0).products()));
    assertEquals(8, sections.get(0).productCount());
    assertEquals(List.of(201, 202, 203, 204, 205, 206), codes(sections.get(1).products()));
    assertEquals(7, sections.get(1).productCount());
    assertEquals(List.of(301, 302), codes(sections.get(2).products()));
    assertEquals(2, sections.get(2).productCount());
    // Tomorrow the gold partner's seven in stock are a ring and the window starts at 6: its seventh, then the first five.
    var tomorrow = ProductsByPartner.sections(entries, partners, 1);
    assertEquals(List.of(1, 2, 3), partnerNumbers(tomorrow));
    assertEquals(List.of(101, 102, 103, 104, 105, 107), codes(tomorrow.get(0).products()));
    assertEquals(List.of(201, 202, 203, 204, 205, 207), codes(tomorrow.get(1).products()));
    assertEquals(List.of(301, 302), codes(tomorrow.get(2).products()));
  }

  @Test
  void theSectionsDoNotDependOnTheOrderTheProductsArriveInAndPagesOfSectionsFollowOneAnother() {
    var partners = new ArrayList<RankedPartner>();
    var entries = new ArrayList<Entry>();
    for (int p = 1; p <= 25; p++) {
      partners.add(ranked(p, PartnerTier.values()[p % 4]));
      entries.addAll(products(p, 1 + p % 9));
    }
    var whole = ProductsByPartner.sections(entries, partners, 11);
    assertEquals(25, whole.size());
    assertEquals(25, whole.stream().map(Section::partnerId).distinct().count());
    var rng = new Random(5);
    for (int size : new int[] {1, 7, 10, 20}) {
      var paged = new ArrayList<Section>();
      for (int from = 0; from < 25; from += size) {
        var arrival = new ArrayList<>(entries);
        Collections.shuffle(arrival, rng); // every request reads the rows in its own order
        var again = ProductsByPartner.sections(arrival, partners, 11);
        paged.addAll(again.subList(from, Math.min(from + size, again.size())));
      }
      assertEquals(whole, paged, "page size " + size);
    }
  }

  @Test
  void noSectionShowsMoreThanSixAndNoProductAppearsInTwoSections() {
    var rng = new Random(77);
    for (int round = 0; round < 40; round++) {
      var partners = new ArrayList<RankedPartner>();
      var entries = new ArrayList<Entry>();
      for (int p = 1; p <= 1 + rng.nextInt(12); p++) {
        if (rng.nextInt(8) > 0) partners.add(ranked(p, PartnerTier.values()[rng.nextInt(4)]));
        for (int n = 1, count = rng.nextInt(15); n <= count; n++)
          entries.add(rng.nextInt(3) == 0 ? soldOut(p * 100 + n) : entry(p * 100 + n));
      }
      Collections.shuffle(partners, rng);
      var sections = ProductsByPartner.sections(entries, partners, rng.nextInt(3000));
      var seen = new HashSet<UUID>();
      for (var s : sections) {
        assertTrue(s.products().size() <= SIX && !s.products().isEmpty());
        assertTrue(s.productCount() >= s.products().size());
        for (var id : s.products()) {
          assertTrue(seen.add(id), "product shown twice, round " + round);
          assertEquals(s.partnerId(), partner((int) id.getLeastSignificantBits() / 100));
        }
      }
    }
    assertEquals(6, SIX);
  }
}
