package com.jovx.api.catalog.model;

import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import java.time.Instant;
import java.util.*;

/**
 * Pure rules of the Store's "recommended" product order (owner decisions 2026-12-07): what a member sees first
 * when the Store opens, a page at a time.
 *
 * <p>Partners come in five groups: the gold partners of today's Home "featured partners" section, the other gold
 * partners, silver, bronze, then regular partners. Inside a group partners keep today's order of the public stores
 * list; regular partners, which that list never rotates, take daily turns here so none is always last.
 *
 * <p>A group gives one product per partner in turn. The first pass stops at {@link #FIRST_PASS_PER_PARTNER}
 * products per partner, so a partner with a long list does not push every other partner off the first pages; the
 * second pass walks the groups again with what is left. A partner's own products alternate between its categories
 * and take daily turns too. Two products of the same category do not follow each other while another partner of
 * the same round can go first. Products that are out of stock come after everything that is in stock.
 *
 * <p>The order depends only on the products, the partners and the day number, so it is the same for everyone all
 * day and a later page continues the earlier one. A product or a tier that changes during the day moves the list
 * once at that moment.
 */
public final class RecommendedProducts {
  private RecommendedProducts() {}

  /** The most products one partner gets before every other partner had its share. */
  public static final int FIRST_PASS_PER_PARTNER = 4;

  private static final int GROUPS = 5;

  /** One visible product, reduced to what the order needs. */
  public record Item(UUID productId, UUID partnerId, UUID categoryId, Instant createdAt, boolean outOfStock) {}

  /**
   * Every product id, in the recommended order.
   *
   * @param partners today's partner order from partners::api; a partner missing from it counts as regular
   * @param day the Damascus day number that drives the turns
   */
  public static List<UUID> order(List<Item> items, List<RankedPartner> partners, long day) {
    var groups = groups(items.stream().map(Item::partnerId).toList(), partners, day);
    var ordered = new ArrayList<UUID>(items.size());
    var last = new UUID[1];
    for (boolean outOfStock : new boolean[] {false, true}) {
      var queues = new HashMap<UUID, Deque<Item>>();
      var byPartner = new HashMap<UUID, List<Item>>();
      for (var i : items)
        if (i.outOfStock() == outOfStock) byPartner.computeIfAbsent(i.partnerId(), k -> new ArrayList<>()).add(i);
      byPartner.forEach((partner, own) -> queues.put(partner, partnerQueue(own, day)));
      for (var group : groups) deal(group, queues, FIRST_PASS_PER_PARTNER, ordered, last);
      for (var group : groups) deal(group, queues, Integer.MAX_VALUE, ordered, last);
    }
    return ordered;
  }

  /**
   * Partner ids per group, in the order they take their turns today. {@code present} are the partners that have a
   * product; those missing from {@code partners} count as regular. Also used by {@link ProductsByPartner}.
   */
  static List<List<UUID>> groups(Collection<UUID> present, List<RankedPartner> partners, long day) {
    var groups = new ArrayList<List<UUID>>();
    for (int g = 0; g < GROUPS; g++) groups.add(new ArrayList<>());
    var known = new HashSet<UUID>();
    for (var p : partners)
      if (known.add(p.partnerId())) groups.get(group(p)).add(p.partnerId());
    var unknown = new TreeMap<String, UUID>();
    for (var partner : present)
      if (!known.contains(partner)) unknown.put(partner.toString(), partner);
    var regular = groups.get(GROUPS - 1);
    regular.addAll(unknown.values());
    groups.set(GROUPS - 1, turned(regular, day));
    return groups;
  }

  private static int group(RankedPartner p) {
    if (p.tier() == PartnerTier.GOLD) return p.homeFeatured() ? 0 : 1;
    return switch (p.tier()) {
      case SILVER -> 2;
      case BRONZE -> 3;
      default -> 4;
    };
  }

  /**
   * One partner's products in the order it offers them: its categories alternate (by id, turning daily), and
   * inside a category the newest product leads the base order, which turns daily as well.
   */
  private static Deque<Item> partnerQueue(List<Item> own, long day) {
    var byCategory = new TreeMap<String, List<Item>>();
    for (var i : own) byCategory.computeIfAbsent(i.categoryId().toString(), k -> new ArrayList<>()).add(i);
    var categories = new ArrayList<Deque<Item>>();
    for (var list : turned(new ArrayList<>(byCategory.values()), day)) {
      list.sort(Comparator.comparing(Item::createdAt).reversed().thenComparing(i -> i.productId().toString()));
      categories.add(new ArrayDeque<>(turned(list, day)));
    }
    var queue = new ArrayDeque<Item>(own.size());
    while (queue.size() < own.size())
      for (var category : categories)
        if (!category.isEmpty()) queue.add(category.poll());
    return queue;
  }

  /**
   * Rounds of one product per partner, until every partner of the group gave {@code perPartner} products or has
   * none left. Inside a round the next partner in line whose product is of another category than the product just
   * placed goes first; when every waiting partner offers that same category, the line is kept.
   */
  private static void deal(List<UUID> group, Map<UUID, Deque<Item>> queues, int perPartner, List<UUID> ordered,
      UUID[] last) {
    var given = new HashMap<UUID, Integer>();
    while (true) {
      var waiting = new ArrayList<UUID>();
      for (var partner : group) {
        var queue = queues.get(partner);
        if (queue != null && !queue.isEmpty() && given.getOrDefault(partner, 0) < perPartner) waiting.add(partner);
      }
      if (waiting.isEmpty()) return;
      while (!waiting.isEmpty()) {
        int next = 0;
        for (int i = 0; i < waiting.size(); i++)
          if (!queues.get(waiting.get(i)).peek().categoryId().equals(last[0])) {
            next = i;
            break;
          }
        var partner = waiting.remove(next);
        var item = queues.get(partner).poll();
        ordered.add(item.productId());
        last[0] = item.categoryId();
        given.merge(partner, 1, Integer::sum);
      }
    }
  }

  /** The list moved one place per day, the same direction as the tier turns of the stores list. */
  private static <T> List<T> turned(List<T> base, long day) {
    int n = base.size();
    if (n < 2) return base;
    int shift = (int) Math.floorMod(day, (long) n);
    var turned = new ArrayList<T>(n);
    for (int i = 0; i < n; i++) turned.add(base.get((i + shift) % n));
    return turned;
  }
}
