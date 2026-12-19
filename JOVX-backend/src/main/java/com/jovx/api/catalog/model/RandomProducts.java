package com.jovx.api.catalog.model;

import com.jovx.api.catalog.model.RecommendedProducts.Item;
import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import java.util.*;

/**
 * Pure rules of the Store's "all" tab order, {@code sort=RANDOM} (owner decisions 2026-12-19, replacing the
 * featured places of 2026-12-15): a random order that changes with every refresh, because the client sends a new
 * seed each time.
 *
 * <ol>
 *   <li>The front is {@link #PER_TIER} random products of the GOLD partners, then {@link #PER_TIER} of the SILVER
 *       partners, then of the BRONZE partners, then of the regular partners (a partner with no tier in force, or
 *       one missing from today's partner order, is regular). The tier is the one in force today.
 *   <li>The draw is over products, not partners: a partner with more products is more likely to show more of
 *       them. The products of a tier are ordered by {@link #shuffleKey} and the first {@link #PER_TIER} are taken,
 *       so the draw is decided by the seed alone and changes with it.
 *   <li>A tier with fewer than {@link #PER_TIER} eligible products gives what it has and the next tier follows
 *       at once; nothing pads the gap.
 *   <li>An out of stock product never takes a front place, and in the rest products in stock come before products
 *       out of stock (2026-12-15, carried over from the recommended order of 2026-12-07). That rule is
 *       {@link #inStockFirst}, the one place to change if out of stock products are hidden instead.
 *   <li>After the front comes every other product in a random order decided by the seed alone, again by
 *       {@link #shuffleKey}. No product appears twice.
 * </ol>
 *
 * <p>The order depends only on the products, the partners' tiers and the seed, never on the order the products
 * arrive in (ties on the key fall back to the product id), so the same seed gives the same list and a later page
 * continues the earlier one. It applies to every RANDOM query: with or without a category, city, favourites or text.
 */
public final class RandomProducts {
  private RandomProducts() {}

  /** The products drawn at the front for each tier. */
  public static final int PER_TIER = 4;

  /** The largest seed: 31 bits, so every client (Flutter web included) holds it exactly. Same as the stores list. */
  public static final long MAX_SEED = Integer.MAX_VALUE;

  /**
   * Every product id, in the RANDOM order.
   *
   * @param partners today's partner order from partners::api, read for each partner's tier; a partner missing
   *     from it counts as regular
   * @param seed the shuffle seed, 0..{@link #MAX_SEED}
   */
  public static List<UUID> order(List<Item> items, List<RankedPartner> partners, long seed) {
    var tiers = new HashMap<UUID, PartnerTier>();
    for (var p : partners) tiers.putIfAbsent(p.partnerId(), p.tier());
    var shuffled = new ArrayList<>(items);
    shuffled.sort(Comparator.<Item>comparingLong(i -> shuffleKey(seed, i.productId()))
        .thenComparing(i -> i.productId().toString()));

    var ordered = new ArrayList<UUID>(items.size());
    var taken = new HashSet<UUID>();
    for (var tier : new PartnerTier[] {PartnerTier.GOLD, PartnerTier.SILVER, PartnerTier.BRONZE, PartnerTier.REGULAR}) {
      int drawn = 0;
      for (var item : shuffled) {
        if (drawn == PER_TIER) break;
        if (item.outOfStock() || tiers.getOrDefault(item.partnerId(), PartnerTier.REGULAR) != tier) continue;
        ordered.add(item.productId());
        taken.add(item.productId());
        drawn++;
      }
    }
    var rest = shuffled.stream().filter(i -> !taken.contains(i.productId())).toList();
    for (var item : inStockFirst(rest)) ordered.add(item.productId());
    return ordered;
  }

  /** Products in stock before those out of stock, each group keeping its order. */
  private static List<Item> inStockFirst(List<Item> items) {
    var result = new ArrayList<Item>(items.size());
    for (var item : items) if (!item.outOfStock()) result.add(item);
    for (var item : items) if (item.outOfStock()) result.add(item);
    return result;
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
