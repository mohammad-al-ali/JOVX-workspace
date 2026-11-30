package com.jovx.api.catalog.model;

import java.math.BigDecimal;
import java.math.BigInteger;
import java.math.RoundingMode;
import java.util.*;
import java.util.function.Predicate;

/**
 * Pure rules of the Home "Biggest discounts" list (owner decisions 2026-11-30).
 *
 * <p>"Biggest" is the discount percent, (price - member price) / price, compared exactly. The list has
 * {@link #SLOTS} slots and at most one product per partner. Slots 1-3 belong to featured partners; the
 * slots they leave unused join the general slots. The first two general slots take the best product of
 * the two categories with the highest percent; the others walk the remaining categories in a daily
 * rotation so every category gets a turn. No category repeats among the general slots until every
 * category was used, then a second round starts with other partners.
 */
public final class TopDiscounts {
  private TopDiscounts() {}

  public static final int SLOTS = 8, FEATURED_SLOTS = 3, TOP_CATEGORY_SLOTS = 2;

  /** One eligible product, reduced to what the ranking needs. */
  public record Offer(UUID productId, UUID partnerId, UUID categoryId, long priceAmount, long memberPriceAmount) {
    long saving() {
      return priceAmount - memberPriceAmount;
    }
  }

  public record Pick(Offer offer, boolean featured) {}

  /** Higher percent first; ties: the larger saving, then the product id as text (the SQL order). */
  public static final Comparator<Offer> BIGGEST_FIRST = ((Comparator<Offer>) (a, b) ->
      BigInteger.valueOf(b.saving()).multiply(BigInteger.valueOf(a.priceAmount()))
          .compareTo(BigInteger.valueOf(a.saving()).multiply(BigInteger.valueOf(b.priceAmount()))))
      .thenComparing(Comparator.comparingLong(Offer::saving).reversed())
      .thenComparing(o -> o.productId().toString());

  /** The percent shown to members: a whole number, rounded down so the badge never shows more than the real discount (17.9 shows 17). */
  public static int percent(long priceAmount, long memberPriceAmount) {
    return BigDecimal.valueOf(priceAmount - memberPriceAmount).multiply(BigDecimal.valueOf(100))
        .divide(BigDecimal.valueOf(priceAmount), 0, RoundingMode.DOWN).intValueExact();
  }

  /** The floor is checked on the exact percent, never on the rounded one (4.6% does not reach 5%). */
  public static boolean reachesFloor(long priceAmount, long memberPriceAmount, BigDecimal floorPercent) {
    return BigDecimal.valueOf(priceAmount - memberPriceAmount).multiply(BigDecimal.valueOf(100))
        .compareTo(floorPercent.multiply(BigDecimal.valueOf(priceAmount))) >= 0;
  }

  /**
   * Fills the slots. {@code pools} are in priority order (the member's city, then every other city): a
   * later pool only fills slots the earlier ones left empty. {@code day} is the calendar day number that
   * drives both rotations, so the order is the same for everyone all day.
   */
  public static List<Pick> select(List<List<Offer>> pools, Predicate<UUID> featuredPartner, long day) {
    var sorted = pools.stream().map(p -> p.stream().sorted(BIGGEST_FIRST).toList()).toList();
    var picks = new ArrayList<Pick>();
    var usedPartners = new HashSet<UUID>();

    for (var pool : sorted) {
      int left = FEATURED_SLOTS - picks.size();
      if (left <= 0) break;
      var best = new TreeMap<String, Offer>(); // by partner id: the stable base order of the daily turns
      for (var o : pool)
        if (featuredPartner.test(o.partnerId()) && !usedPartners.contains(o.partnerId()))
          best.putIfAbsent(o.partnerId().toString(), o);
      var partners = List.copyOf(best.values());
      var chosen = new ArrayList<Offer>();
      for (int i = 0; i < Math.min(left, partners.size()); i++)
        chosen.add(partners.size() <= left ? partners.get(i) : partners.get(turn(day, i, partners.size())));
      chosen.sort(BIGGEST_FIRST);
      for (var o : chosen) {
        picks.add(new Pick(o, true));
        usedPartners.add(o.partnerId());
      }
    }

    int topLeft = TOP_CATEGORY_SLOTS;
    var general = new ArrayList<Offer>();
    for (var pool : sorted) {
      var usedCategories = new HashSet<UUID>();
      general.forEach(o -> usedCategories.add(o.categoryId()));
      while (picks.size() < SLOTS) {
        boolean freshRound = usedCategories.isEmpty();
        int before = picks.size();
        while (topLeft > 0 && picks.size() < SLOTS) {
          var top = pool.stream()
              .filter(o -> !usedPartners.contains(o.partnerId()) && !usedCategories.contains(o.categoryId())).findFirst();
          if (top.isEmpty()) break;
          take(top.get(), picks, general, usedPartners, usedCategories);
          topLeft--;
        }
        var categories = pool.stream().map(Offer::categoryId).filter(c -> !usedCategories.contains(c))
            .map(UUID::toString).distinct().sorted().toList();
        for (int i = 0; i < categories.size() && picks.size() < SLOTS; i++) {
          String category = categories.get(turn(day, i, categories.size()));
          pool.stream().filter(o -> o.categoryId().toString().equals(category) && !usedPartners.contains(o.partnerId()))
              .findFirst().ifPresent(o -> take(o, picks, general, usedPartners, usedCategories));
        }
        if (picks.size() == before && freshRound) break;
        usedCategories.clear(); // every category had its turn: next round, other partners
      }
    }
    return List.copyOf(picks);
  }

  private static int turn(long day, int step, int size) {
    return (int) Math.floorMod(day + step, (long) size);
  }

  private static void take(Offer o, List<Pick> picks, List<Offer> general, Set<UUID> usedPartners, Set<UUID> usedCategories) {
    picks.add(new Pick(o, false));
    general.add(o);
    usedPartners.add(o.partnerId());
    usedCategories.add(o.categoryId());
  }
}
