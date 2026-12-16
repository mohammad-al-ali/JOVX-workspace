package com.jovx.api.partners.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.model.PartnerModels.DirectoryStore;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.*;
import org.junit.jupiter.api.Test;

/** The RANDOM order of the stores list (owner decision 2026-12-14): decided by the seed and the partner id only. */
class PartnerShuffleTest {
  private static final Instant SINCE = Instant.parse("2026-01-01T00:00:00Z");
  private static final PartnerTier[] TIERS = PartnerTier.values();

  private static UUID partnerId(int partner) {
    return new UUID(0xA11CEL, partner);
  }

  /** A store of partner {@code partner}; store ids are unique per call of {@link #stores}. */
  private static DirectoryStore store(int n, int partner, PartnerTier tier, String name) {
    return new DirectoryStore(new UUID(0, n), partnerId(partner), name, new UUID(7, 7), "مطاعم", BigDecimal.TEN, tier,
        tier.featured() ? SINCE : null, null, new UUID(8, 8), "دمشق", "المزة", null, null, null, null, null);
  }

  /** {@code partners} partners of mixed tiers; every third one has two stores (the second sorts after the first). */
  private static List<DirectoryStore> stores(int partners) {
    var rows = new ArrayList<DirectoryStore>();
    int n = 1;
    for (int p = 1; p <= partners; p++) {
      var tier = TIERS[p % TIERS.length];
      rows.add(store(n++, p, tier, "متجر " + p + " أ"));
      if (p % 3 == 0) rows.add(store(n++, p, tier, "متجر " + p + " ب"));
    }
    return rows;
  }

  private static List<UUID> partnerOrder(List<DirectoryStore> rows) {
    return rows.stream().map(DirectoryStore::partnerId).distinct().toList();
  }

  @Test
  void theMixingFunctionIsSplitMix64() {
    // The first output of the reference SplitMix64 generator started at state 0.
    assertEquals(0xE220A8397B1DCDAFL, PartnerTiers.mix(0));
    assertEquals(0x6E789E6AA1B965F4L, PartnerTiers.mix(0x9E3779B97F4A7C15L), "the second output");
  }

  @Test
  void theSameSeedGivesTheSameListWhateverOrderTheRowsArriveIn() {
    var rows = stores(12);
    var expected = PartnerTiers.shuffled(rows, 42);
    var rng = new Random(1);
    for (int i = 0; i < 20; i++) {
      var arrival = new ArrayList<>(rows);
      Collections.shuffle(arrival, rng);
      assertEquals(expected, PartnerTiers.shuffled(arrival, 42));
    }
    assertEquals(expected, PartnerTiers.shuffled(rows, 42), "and again");
  }

  @Test
  void differentSeedsGiveManyDifferentOrders() {
    var rows = stores(12);
    var orders = new HashSet<List<UUID>>();
    for (long seed = 0; seed < 50; seed++) orders.add(partnerOrder(PartnerTiers.shuffled(rows, seed)));
    assertTrue(orders.size() >= 40, "distinct orders over seeds 0..49: " + orders.size());
    assertNotEquals(partnerOrder(PartnerTiers.shuffled(rows, 7)), partnerOrder(PartnerTiers.shuffled(rows, 8)));
  }

  @Test
  void everyStoreAppearsOnceAndAPartnersStoresAreAdjacentInNameOrder() {
    var rows = stores(12);
    for (long seed : new long[] {0, 1, 2, 99, PartnerTiers.MAX_SEED}) {
      var out = PartnerTiers.shuffled(rows, seed);
      assertEquals(rows.size(), out.size());
      assertEquals(new HashSet<>(rows), new HashSet<>(out), "no store lost or repeated, seed " + seed);
      var seen = new HashSet<UUID>();
      UUID current = null;
      for (var r : out) {
        if (!r.partnerId().equals(current)) {
          assertTrue(seen.add(r.partnerId()), "partner " + r.partnerId() + " comes back, seed " + seed);
          current = r.partnerId();
        }
      }
      for (int p = 3; p <= 12; p += 3) {
        int at = partnerOrderOfStores(out, partnerId(p));
        assertEquals("متجر " + p + " أ", out.get(at).name());
        assertEquals("متجر " + p + " ب", out.get(at + 1).name());
      }
    }
  }

  private static int partnerOrderOfStores(List<DirectoryStore> rows, UUID partner) {
    for (int i = 0; i < rows.size(); i++) if (rows.get(i).partnerId().equals(partner)) return i;
    throw new AssertionError("missing " + partner);
  }

  @Test
  void noTierGoesFirstAndNoPartnerIsFavoured() {
    int partners = 10, seeds = 2000;
    var rows = new ArrayList<DirectoryStore>();
    for (int p = 1; p <= partners; p++) rows.add(store(p, p, TIERS[p % TIERS.length], "متجر " + p));
    var first = new int[partners + 1];
    var positions = new long[partners + 1];
    for (long seed = 0; seed < seeds; seed++) {
      var out = PartnerTiers.shuffled(rows, seed);
      for (int i = 0; i < out.size(); i++) {
        int p = (int) out.get(i).partnerId().getLeastSignificantBits();
        positions[p] += i;
        if (i == 0) first[p]++;
      }
    }
    int minFirst = Integer.MAX_VALUE, maxFirst = 0;
    double minMean = Double.MAX_VALUE, maxMean = 0;
    for (int p = 1; p <= partners; p++) {
      minFirst = Math.min(minFirst, first[p]);
      maxFirst = Math.max(maxFirst, first[p]);
      double mean = positions[p] / (double) seeds;
      minMean = Math.min(minMean, mean);
      maxMean = Math.max(maxMean, mean);
      assertTrue(first[p] >= 140 && first[p] <= 260, "partner " + p + " was first " + first[p] + " times of " + seeds);
      assertTrue(Math.abs(mean - 4.5) <= 0.35, "partner " + p + " has mean position " + mean);
    }
    // Observed with the SplitMix64 key: first 173..219 of 2000 (expected 200), mean position 4.372..4.640 (middle 4.5).
    // The bounds are 4.5 standard deviations from the expected 200 (sigma is near 13.4); the run is deterministic
    // anyway, because it uses fixed seeds and fixed ids.
    assertTrue(minFirst >= 140 && maxFirst <= 260 && minMean > 4.15 && maxMean < 4.85, minFirst + " " + maxFirst);
  }

  @Test
  void theOrderOfAFixedSeedAndFixedIdsNeverChanges() {
    var rows = new ArrayList<DirectoryStore>();
    for (int p = 1; p <= 6; p++) rows.add(store(p, p, TIERS[p % TIERS.length], "متجر " + p));
    var order = PartnerTiers.shuffled(rows, 20261214).stream()
        .map(r -> (int) r.partnerId().getLeastSignificantBits()).toList();
    assertEquals(EXPECTED_ORDER, order);
  }

  /** Partner numbers in the order seed 20261214 gives; written down once, so a changed mixing function fails. */
  private static final List<Integer> EXPECTED_ORDER = List.of(6, 2, 3, 1, 5, 4);

  @Test
  void theOrderOfTwoPartnersNeverDependsOnTheArrivalOrder() {
    // Two real partners cannot be made to share a key; the tie rule (partner id as text) is a last resort.
    var a = store(1, 1, PartnerTier.GOLD, "س");
    var b = store(2, 2, PartnerTier.REGULAR, "س");
    for (long seed = 0; seed < 20; seed++)
      assertEquals(PartnerTiers.shuffled(List.of(a, b), seed), PartnerTiers.shuffled(List.of(b, a), seed));
  }
}
