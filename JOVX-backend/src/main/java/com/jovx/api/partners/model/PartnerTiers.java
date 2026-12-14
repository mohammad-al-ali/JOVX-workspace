package com.jovx.api.partners.model;

import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.api.PartnerTime;
import com.jovx.api.partners.model.PartnerModels.DirectoryStore;
import java.time.Clock;
import java.time.LocalDate;
import java.util.*;

/**
 * Pure tier rules (owner decisions 2026-12-01): when a tier is in force, what an administrator may grant, and the
 * order partners are shown in. No clock of its own and no storage: callers pass the time and the rows.
 */
public final class PartnerTiers {
  private PartnerTiers() {}

  /** The furthest expiry an administrator may set, counted from today. */
  public static final int MAX_YEARS = 5;
  /** Tiers that are shown first, best first. */
  private static final List<PartnerTier> FEATURED_ORDER = List.of(PartnerTier.GOLD, PartnerTier.SILVER, PartnerTier.BRONZE);

  /** Today's date in Damascus; a tier lasts through the whole of its last day. */
  public static LocalDate today(Clock clock) {
    return PartnerTime.today(clock);
  }

  /** The Damascus day number the daily rotation is keyed by (same as the home top discounts). */
  public static long day(Clock clock) {
    return today(clock).toEpochDay();
  }

  /** The tier in force: the stored one until the end of its last day, otherwise regular. Never writes. */
  public static PartnerTier effective(String tier, LocalDate until, LocalDate today) {
    if (tier == null || until == null || today.isAfter(until)) return PartnerTier.REGULAR;
    try {
      return PartnerTier.valueOf(tier);
    } catch (IllegalArgumentException unknown) {
      return PartnerTier.REGULAR;
    }
  }

  /**
   * Checks what administration asks for. A tier needs an expiry that is today or later and within five years;
   * making a partner regular takes no expiry and refuses one.
   *
   * @return the error code, or null when the request is acceptable
   */
  public static String validateGrant(PartnerTier tier, LocalDate expiresOn, LocalDate today) {
    if (tier == PartnerTier.REGULAR) return expiresOn == null ? null : "INVALID_TIER_EXPIRY";
    if (expiresOn == null || expiresOn.isBefore(today) || expiresOn.isAfter(today.plusYears(MAX_YEARS)))
      return "INVALID_TIER_EXPIRY";
    return null;
  }

  /**
   * The default order: gold, silver, bronze, then regular. Inside each of the three tiers partners take turns:
   * the base order is (tier since, partner id) and moves one place per Damascus day, so everyone sees the same
   * order for a day and each partner reaches the front in turn. A partner's stores stay together. Regular
   * partners are not rotated: store name, then id.
   *
   * <p>A partner joining or leaving a tier changes the base list, so the order jumps once at that moment.
   */
  public static List<DirectoryStore> order(List<DirectoryStore> rows, long day) {
    var position = new HashMap<UUID, Integer>();
    for (var tier : FEATURED_ORDER) {
      var partners = new HashMap<UUID, java.time.Instant>();
      for (var r : rows) if (r.tier() == tier) partners.putIfAbsent(r.partnerId(), r.tierSince());
      var base = new ArrayList<>(partners.keySet());
      base.sort(Comparator.comparing((UUID p) -> partners.get(p), Comparator.nullsLast(Comparator.naturalOrder()))
          .thenComparing(Comparator.naturalOrder()));
      int n = base.size();
      for (int i = 0; i < n; i++) position.put(base.get(i), (int) Math.floorMod(i - day, (long) n));
    }
    var sorted = new ArrayList<>(rows);
    sorted.sort(Comparator.<DirectoryStore>comparingInt(r -> rank(r.tier()))
        .thenComparingInt(r -> r.tier().featured() ? position.get(r.partnerId()) : 0)
        .thenComparing(nameOrder()));
    return sorted;
  }

  /** The largest seed of the RANDOM sort: 31 bits, so every client (Flutter web included) holds it exactly. */
  public static final long MAX_SEED = Integer.MAX_VALUE;

  /**
   * The RANDOM order (owner decision 2026-12-14): partners in a pseudo-random order decided only by the seed and the
   * partner id, with no tier priority and no daily turn. A partner's stores stay together, in {@link #nameOrder()}.
   * The same seed over the same rows gives the same list whatever order the rows arrive in, on every run and every
   * server, so offset and limit page through one stable list. Two partners with the same key (practically never) are
   * ordered by the partner id as text.
   */
  public static List<DirectoryStore> shuffled(List<DirectoryStore> rows, long seed) {
    var keys = new HashMap<UUID, Long>();
    for (var r : rows) keys.computeIfAbsent(r.partnerId(), p -> shuffleKey(seed, p));
    var sorted = new ArrayList<>(rows);
    sorted.sort(Comparator.<DirectoryStore>comparingLong(r -> keys.get(r.partnerId()))
        .thenComparing(r -> r.partnerId().toString())
        .thenComparing(nameOrder()));
    return sorted;
  }

  /** The seed is mixed first, then each half of the id is folded in and mixed again. */
  static long shuffleKey(long seed, UUID partner) {
    long h = mix(seed);
    h = mix(h ^ partner.getMostSignificantBits());
    return mix(h ^ partner.getLeastSignificantBits());
  }

  /** The SplitMix64 finalizer (the increment first), so neighbouring inputs give unrelated outputs. */
  static long mix(long x) {
    long z = x + 0x9E3779B97F4A7C15L;
    z = (z ^ (z >>> 30)) * 0xBF58476D1CE4E5B9L;
    z = (z ^ (z >>> 27)) * 0x94D049BB133111EBL;
    return z ^ (z >>> 31);
  }

  /**
   * Store name in Arabic collation (diacritics and hamza forms do not split neighbours), then id. A fresh collator
   * per call because collators are not thread safe.
   */
  public static Comparator<DirectoryStore> nameOrder() {
    var collator = java.text.Collator.getInstance(Locale.forLanguageTag("ar"));
    return Comparator.comparing(DirectoryStore::name, collator).thenComparing(DirectoryStore::id);
  }

  /** Stores of featured partners only, in {@link #order(List, long)} order ("view all" of the home section). */
  public static List<DirectoryStore> featuredStores(List<DirectoryStore> rows, long day) {
    return order(rows.stream().filter(r -> r.tier().featured()).toList(), day);
  }

  /** The most cards the home section shows (owner decision 2026-12-04). */
  public static final int HOME_SECTION = 3;

  /**
   * The home section: one card per gold partner only (owner decision 2026-12-04), up to {@code limit} and never
   * more than {@link #HOME_SECTION}, in the gold rotation of {@link #order(List, long)}: the cards are the first
   * gold partners of the default stores list for the same rows and day. The card is the partner's first store;
   * {@code storeCount} counts the partner's stores among the rows given. No gold partner means no card.
   */
  public static List<FeaturedCard> featuredPartners(List<DirectoryStore> rows, long day, int limit) {
    var ordered = order(rows.stream().filter(r -> r.tier() == PartnerTier.GOLD).toList(), day);
    limit = Math.min(limit, HOME_SECTION);
    var counts = new HashMap<UUID, Integer>();
    for (var r : ordered) counts.merge(r.partnerId(), 1, Integer::sum);
    var seen = new HashSet<UUID>();
    var cards = new ArrayList<FeaturedCard>();
    for (var r : ordered) {
      if (cards.size() >= limit) break;
      if (seen.add(r.partnerId())) cards.add(new FeaturedCard(r, counts.get(r.partnerId())));
    }
    return cards;
  }

  /**
   * Every partner of the rows once, in {@link #order(List, long)} order, for neighbours that rank partner content
   * (the Store's recommended products). A partner is marked when it has a card in the full Home section
   * ({@link #featuredPartners(List, long, int)} with {@link #HOME_SECTION}) for the same rows and day.
   */
  public static List<RankedPartner> dailyPartners(List<DirectoryStore> rows, long day) {
    var home = new HashSet<UUID>();
    for (var card : featuredPartners(rows, day, HOME_SECTION)) home.add(card.store().partnerId());
    var seen = new HashSet<UUID>();
    var partners = new ArrayList<RankedPartner>();
    for (var r : order(rows, day))
      if (seen.add(r.partnerId())) partners.add(new RankedPartner(r.partnerId(), r.tier(), home.contains(r.partnerId())));
    return partners;
  }

  /** One home card: the partner's first store and how many stores it has. */
  public record FeaturedCard(DirectoryStore store, int storeCount) {}

  /** Distance in whole metres between two map points (spherical earth, 6,371 km). */
  public static int haversine(double lat1, double lng1, double lat2, double lng2) {
    double p1 = Math.toRadians(lat1), p2 = Math.toRadians(lat2);
    double dp = p2 - p1, dl = Math.toRadians(lng2 - lng1);
    double a = Math.sin(dp / 2) * Math.sin(dp / 2) + Math.cos(p1) * Math.cos(p2) * Math.sin(dl / 2) * Math.sin(dl / 2);
    return (int) Math.round(2 * 6_371_000d * Math.asin(Math.min(1, Math.sqrt(a))));
  }

  private static int rank(PartnerTier tier) {
    return switch (tier) {
      case GOLD -> 0;
      case SILVER -> 1;
      case BRONZE -> 2;
      case REGULAR -> 3;
    };
  }
}
