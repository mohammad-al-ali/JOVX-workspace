package com.jovx.api.catalog.model;

import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import java.time.Instant;
import java.util.*;

/**
 * Pure rules of a Store category tab, a category's products in sections, one per partner (owner decisions
 * 2026-12-15).
 *
 * <ol>
 *   <li>A partner with at least one visible product in the category has one section; a partner with none has no
 *       section.
 *   <li>Sections come gold partners first, then silver, then bronze, then regular partners, each group in the
 *       partners' order of today, grouped as {@link RecommendedProducts} groups them (regular partners take daily
 *       turns there too, so none is always last).
 *   <li>A section shows at most {@link #PRODUCTS_PER_SECTION} of the partner's products of the category, and says how
 *       many it has in all ({@link Section#productCount()}: products in stock and out of stock), so the app can
 *       offer "view all" when there are more.
 *   <li>Which products: the partner's products in stock are a ring (newest first) and the day takes a window of
 *       {@link #PRODUCTS_PER_SECTION} of them starting at {@code floorMod(day * 6, ring size)}, so today the first
 *       six and tomorrow the next six; the step is the number of places the window fills (the lesson of
 *       {@link TopDiscounts}), so consecutive days tile the ring. With fewer than six in stock, all of them are
 *       shown and the places left go to the products out of stock, taken the same way. Products in stock always
 *       come before products out of stock, and inside each the shown products keep the newest first order.
 * </ol>
 *
 * <p>The result depends only on the products, the partners and the day number, so it is the same for everyone all
 * day and a later page of sections continues the earlier one.
 */
public final class ProductsByPartner {
  private ProductsByPartner() {}

  /** The most products one section shows. */
  public static final int PRODUCTS_PER_SECTION = 6;

  /** Sections per page: the default, and the most a request may ask for. */
  public static final int DEFAULT_SECTIONS = 10, MAX_SECTIONS = 20;

  /** One visible product of the category, reduced to what the sections need. */
  public record Entry(UUID productId, UUID partnerId, UUID storeId, Instant createdAt, boolean outOfStock) {}

  /**
   * One section. {@code storeIds} are the partner's stores that have a visible product of the category (sorted by
   * id text); {@code productCount} counts all of the partner's visible products of the category; {@code products} are
   * the shown ones, in stock first, newest first.
   */
  public record Section(UUID partnerId, PartnerTier tier, List<UUID> storeIds, int productCount, List<UUID> products) {}

  /**
   * Every section of the category, in the order they are shown.
   *
   * @param partners today's partner order from partners::api; a partner missing from it counts as regular
   * @param day the Damascus day number that drives the turns
   */
  public static List<Section> sections(List<Entry> entries, List<RankedPartner> partners, long day) {
    var byPartner = new HashMap<UUID, List<Entry>>();
    for (var e : entries) byPartner.computeIfAbsent(e.partnerId(), k -> new ArrayList<>()).add(e);
    var tiers = new HashMap<UUID, PartnerTier>();
    for (var p : partners) tiers.putIfAbsent(p.partnerId(), p.tier());

    var sections = new ArrayList<Section>(byPartner.size());
    for (var group : RecommendedProducts.groups(byPartner.keySet(), partners, day)) {
      for (var partner : group) {
        var own = byPartner.get(partner);
        if (own == null) continue;
        var storeIds = own.stream().map(Entry::storeId).distinct().sorted(Comparator.comparing(UUID::toString)).toList();
        sections.add(new Section(partner, tiers.getOrDefault(partner, PartnerTier.REGULAR), storeIds, own.size(),
            shown(own, day)));
      }
    }
    return sections;
  }

  /** The products one partner shows today: in stock first, then out of stock, newest first inside each. */
  static List<UUID> shown(List<Entry> own, long day) {
    var inStock = ring(own, false);
    var outOfStock = ring(own, true);
    var shown = new ArrayList<UUID>(PRODUCTS_PER_SECTION);
    shown.addAll(window(inStock, PRODUCTS_PER_SECTION, day));
    shown.addAll(window(outOfStock, PRODUCTS_PER_SECTION - shown.size(), day));
    return shown;
  }

  /** The partner's products of one stock state, newest first (then product id as text). */
  private static List<Entry> ring(List<Entry> own, boolean outOfStock) {
    var ring = new ArrayList<Entry>();
    for (var e : own) if (e.outOfStock() == outOfStock) ring.add(e);
    ring.sort(Comparator.comparing(Entry::createdAt).reversed().thenComparing(e -> e.productId().toString()));
    return ring;
  }

  /**
   * {@code places} entries of the ring starting at {@code floorMod(day * places, n)}, wrapping round, returned in
   * ring order (newest first). All of them when the ring is not longer than the places.
   */
  private static List<UUID> window(List<Entry> ring, int places, long day) {
    int n = ring.size();
    if (n == 0 || places <= 0) return List.of();
    int count = Math.min(places, n);
    int start = (int) Math.floorMod(day * (long) count, (long) n);
    var indexes = new TreeSet<Integer>();
    for (int i = 0; i < count; i++) indexes.add((start + i) % n);
    var chosen = new ArrayList<UUID>(count);
    for (int index : indexes) chosen.add(ring.get(index).productId());
    return chosen;
  }
}
