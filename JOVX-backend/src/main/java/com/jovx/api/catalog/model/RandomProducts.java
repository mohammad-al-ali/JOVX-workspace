package com.jovx.api.catalog.model;

import com.jovx.api.catalog.model.RecommendedProducts.Item;
import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import java.util.*;

/**
 * Pure rules of the Store's "all" tab order, {@code sort=RANDOM} (owner decisions 2026-12-15): a random order that
 * changes with every refresh, whose first {@link #FEATURED_PLACES} places belong to the featured partners in turns.
 *
 * <ol>
 *   <li>Featured partners are the partners with a tier in force today: gold, silver and bronze.
 *   <li>The first {@link #FEATURED_PLACES} places are filled in rounds: in each round every featured partner gives
 *       one product, gold partners first, then silver, then bronze (inside a tier, the partners' order of today, the
 *       one {@link RecommendedProducts} uses), until the places are filled or the featured partners have no product
 *       left. A partner's own products take daily turns: its products are a ring (newest first) and the day takes a
 *       window of the products it gives, starting at {@code floorMod(day * given, ring size)}, so a partner that
 *       gives {@code g} products shows the next {@code g} tomorrow.
 *   <li>With more featured partners than places, the partners take daily turns too: they are a ring (by partner id
 *       text) and the day takes a window of {@link #FEATURED_PLACES} partners starting at
 *       {@code floorMod(day * FEATURED_PLACES, n)}. The step is the number of places the window fills (the lesson of
 *       {@link TopDiscounts}), so consecutive days tile the ring and every featured partner gets the same share of
 *       days whatever its tier. Inside the chosen partners the rounds keep the tier order.
 *   <li>After them comes every other product (the featured partners' remaining products included) in a random order
 *       decided by the seed alone: the products are sorted by {@link #shuffleKey}. No product appears twice.
 *   <li>An out of stock product never takes a featured place, and in the random part products in stock come before
 *       products out of stock (owner decision 2026-12-15, carried over from the recommended order of 2026-12-07).
 * </ol>
 *
 * <p>The order depends only on the products, the partners, the day number and the seed, never on the order the
 * products arrive in, so the same seed on the same day gives the same list and a later page continues the earlier
 * one. The featured places do not depend on the seed: they are the same all day; only the rest is shuffled.
 */
public final class RandomProducts {
  private RandomProducts() {}

  /** The places at the front of the list that belong to the featured partners. */
  public static final int FEATURED_PLACES = 20;

  /** The largest seed: 31 bits, so every client (Flutter web included) holds it exactly. Same as the stores list. */
  public static final long MAX_SEED = Integer.MAX_VALUE;

  /**
   * Every product id, in the RANDOM order.
   *
   * @param partners today's partner order from partners::api; a partner missing from it counts as regular
   * @param day the Damascus day number that drives the turns
   * @param seed the shuffle seed, 0..{@link #MAX_SEED}
   */
  public static List<UUID> order(List<Item> items, List<RankedPartner> partners, long day, long seed) {
    var featured = featured(items, partners);
    var placed = featuredPlaces(featured, day);
    var taken = new HashSet<>(placed);
    var rest = new ArrayList<Item>(items.size());
    for (var item : items) if (!taken.contains(item.productId())) rest.add(item);

    var ordered = new ArrayList<UUID>(items.size());
    ordered.addAll(placed);
    for (boolean outOfStock : new boolean[] {false, true}) {
      var group = new ArrayList<Item>();
      for (var item : rest) if (item.outOfStock() == outOfStock) group.add(item);
      group.sort(Comparator.<Item>comparingLong(i -> shuffleKey(seed, i.productId()))
          .thenComparing(i -> i.productId().toString()));
      for (var item : group) ordered.add(item.productId());
    }
    return ordered;
  }

  /** One featured partner with the products it may give a featured place: only those in stock, newest first. */
  private record Candidate(UUID partnerId, PartnerTier tier, int rank, List<Item> ring) {}

  /** Featured partners that have an in-stock product, in today's tier order (gold, silver, bronze; then today's turn). */
  private static List<Candidate> featured(List<Item> items, List<RankedPartner> partners) {
    var stock = new HashMap<UUID, List<Item>>();
    for (var item : items)
      if (!item.outOfStock()) stock.computeIfAbsent(item.partnerId(), k -> new ArrayList<>()).add(item);
    var seen = new HashSet<UUID>();
    var result = new ArrayList<Candidate>();
    int rank = 0;
    for (var p : partners) {
      if (!seen.add(p.partnerId())) continue;
      rank++;
      var ring = stock.get(p.partnerId());
      if (!p.tier().featured() || ring == null) continue;
      ring.sort(Comparator.comparing(Item::createdAt).reversed().thenComparing(i -> i.productId().toString()));
      result.add(new Candidate(p.partnerId(), p.tier(), rank, ring));
    }
    // Gold, then silver, then bronze, whatever order the caller listed them in; inside a tier, today's order.
    result.sort(Comparator.<Candidate>comparingInt(c -> tierRank(c.tier())).thenComparingInt(Candidate::rank));
    return result;
  }

  /** The product ids of the featured places, in the order they are shown. */
  private static List<UUID> featuredPlaces(List<Candidate> featured, long day) {
    var taking = chosenPartners(featured, day);
    // Rounds, counted first: how many products each partner gives decides which of its products the day takes.
    var given = new HashMap<UUID, Integer>();
    var rounds = new ArrayList<List<Candidate>>();
    int filled = 0;
    for (int round = 0; filled < FEATURED_PLACES; round++) {
      var thisRound = new ArrayList<Candidate>();
      for (var c : taking) {
        if (filled + thisRound.size() >= FEATURED_PLACES) break;
        if (round < c.ring().size()) thisRound.add(c);
      }
      if (thisRound.isEmpty()) break;
      for (var c : thisRound) given.merge(c.partnerId(), 1, Integer::sum);
      filled += thisRound.size();
      rounds.add(thisRound);
    }
    var places = new ArrayList<UUID>(filled);
    var turn = new HashMap<UUID, Integer>();
    for (var round : rounds) {
      for (var c : round) {
        int size = c.ring().size();
        int start = (int) Math.floorMod(day * (long) given.get(c.partnerId()), (long) size);
        int n = turn.merge(c.partnerId(), 1, Integer::sum) - 1;
        places.add(c.ring().get((start + n) % size).productId());
      }
    }
    return places;
  }

  /**
   * The partners that take part today, still in tier order. All of them up to {@link #FEATURED_PLACES}; beyond
   * that, a window of that many partners of the ring by partner id text.
   */
  private static List<Candidate> chosenPartners(List<Candidate> featured, long day) {
    int n = featured.size();
    if (n <= FEATURED_PLACES) return featured;
    var ring = new ArrayList<>(featured);
    ring.sort(Comparator.comparing(c -> c.partnerId().toString()));
    int start = (int) Math.floorMod(day * (long) FEATURED_PLACES, (long) n);
    var window = new HashSet<UUID>();
    for (int i = 0; i < FEATURED_PLACES; i++) window.add(ring.get((start + i) % n).partnerId());
    return featured.stream().filter(c -> window.contains(c.partnerId())).toList();
  }

  private static int tierRank(PartnerTier tier) {
    return switch (tier) {
      case GOLD -> 0;
      case SILVER -> 1;
      default -> 2;
    };
  }

  /**
   * The shuffle key of a product: the same mixing as the RANDOM stores list ({@code PartnerTiers.shuffleKey}, which
   * is not reachable through partners::api): the seed is mixed first, then each half of the id is folded in and
   * mixed again.
   */
  static long shuffleKey(long seed, UUID id) {
    long h = mix(seed);
    h = mix(h ^ id.getMostSignificantBits());
    return mix(h ^ id.getLeastSignificantBits());
  }

  /** The SplitMix64 finalizer (the increment first), so neighbouring inputs give unrelated outputs. */
  static long mix(long x) {
    long z = x + 0x9E3779B97F4A7C15L;
    z = (z ^ (z >>> 30)) * 0xBF58476D1CE4E5B9L;
    z = (z ^ (z >>> 27)) * 0x94D049BB133111EBL;
    return z ^ (z >>> 31);
  }
}
