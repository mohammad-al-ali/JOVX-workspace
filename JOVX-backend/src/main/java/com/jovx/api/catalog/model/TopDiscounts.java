package com.jovx.api.catalog.model;

import java.math.BigDecimal;
import java.math.BigInteger;
import java.math.RoundingMode;
import java.util.*;

/**
 * Pure rules of the Home "Biggest discounts" list: the owner decision of 2026-12-14, which replaces the
 * list rules of 2026-11-30 (the category top slots and the category daily rotation are gone).
 *
 * <ol>
 *   <li>The list has {@link #SLOTS} places and each partner appears with one product only: the partner's
 *       biggest discount ({@link #BIGGEST_FIRST}: higher exact percent, ties by the larger saving, then the
 *       product id as text).
 *   <li>{@link #TOP_SLOTS} places are fixed: they belong to the partners whose best product has the biggest
 *       discount.
 *   <li>The other {@link #TURN_SLOTS} places go in turns to all the remaining partners: every day
 *       {@link #TURN_SLOTS} other partners enter, until every remaining partner has had a turn, then the
 *       turns start again. No eligible partner is left out. The remaining partners are ordered by partner
 *       id text and the day takes a window of that ring: {@code p} places (the turn places that pool
 *       fills: {@link #TURN_SLOTS} when no earlier pool took one) starting at index
 *       {@code floorMod(day * p, n)} ({@code n} = remaining partners), wrapping round. The step is {@code p}, so
 *       consecutive days tile the ring and each partner gets the same number of turns.
 *   <li>The chosen products are shown from the biggest discount to the smallest, fixed and rotating mixed.
 *   <li>The member's city comes first: the pools are in priority order (the member's city, then every other
 *       city) and a later pool only fills the places the earlier ones left: for each pool, first the fixed
 *       places still free (that pool's best partners), then the turn places still free (that pool's
 *       remaining partners). A partner an earlier pool already placed is skipped. {@code day} is the
 *       calendar day number (Syria time), so the list is the same for everyone during one day.
 * </ol>
 *
 * <p>To change the split of places only {@link #TOP_SLOTS} and {@link #TURN_SLOTS} change.
 *
 * <p>Eligibility (visible, in stock, at or above the minimum percent) is decided before this class, see
 * {@link #reachesFloor}. Featured partners are not part of the 2026-12-14 decision: how they enter this
 * list must be decided again with the owner when they are wired, so there is no featured rule here.
 */
public final class TopDiscounts {
  private TopDiscounts() {}

  /** Places that belong to the biggest discounts, and places that go in turns. The only two numbers to edit to change the split. */
  public static final int TOP_SLOTS = 4, TURN_SLOTS = 4;

  public static final int SLOTS = TOP_SLOTS + TURN_SLOTS;

  /** One eligible product, reduced to what the ranking needs. */
  public record Offer(UUID productId, UUID partnerId, long priceAmount, long memberPriceAmount) {
    long saving() {
      return priceAmount - memberPriceAmount;
    }
  }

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

  /** Fills the places and returns them biggest discount first. {@code pools} are in priority order, see the class rules. */
  public static List<Offer> select(List<List<Offer>> pools, long day) {
    var picks = new ArrayList<Offer>();
    var placed = new HashSet<UUID>();
    int fixedFree = TOP_SLOTS, turnFree = TURN_SLOTS;

    for (var pool : pools) {
      if (fixedFree + turnFree == 0) break;
      var best = bestPerPartner(pool, placed);

      var fixed = best.subList(0, Math.min(fixedFree, best.size()));
      var remaining = new ArrayList<>(best.subList(fixed.size(), best.size()));
      remaining.sort(Comparator.comparing(o -> o.partnerId().toString())); // the stable ring of the turns
      var turns = window(remaining, turnFree, day);

      for (var o : fixed) placed.add(o.partnerId());
      for (var o : turns) placed.add(o.partnerId());
      picks.addAll(fixed);
      picks.addAll(turns);
      fixedFree -= fixed.size();
      turnFree -= turns.size();
    }
    picks.sort(BIGGEST_FIRST);
    return List.copyOf(picks);
  }

  /** The best product of every partner of the pool that is not placed yet, biggest discount first. */
  private static List<Offer> bestPerPartner(List<Offer> pool, Set<UUID> placed) {
    var best = new LinkedHashMap<UUID, Offer>();
    pool.stream().sorted(BIGGEST_FIRST).filter(o -> !placed.contains(o.partnerId()))
        .forEach(o -> best.putIfAbsent(o.partnerId(), o));
    return List.copyOf(best.values());
  }

  /** {@code places} entries of the ring starting at {@code floorMod(day * places, n)}, wrapping round: the step is the number of places filled, so consecutive days tile the ring. All of them when n <= places. */
  private static List<Offer> window(List<Offer> ring, int places, long day) {
    int n = ring.size();
    if (n == 0 || places <= 0) return List.of();
    int count = Math.min(places, n);
    int start = (int) Math.floorMod(day * (long) places, (long) n);
    var chosen = new ArrayList<Offer>(count);
    for (int i = 0; i < count; i++) chosen.add(ring.get((start + i) % n));
    return chosen;
  }
}
