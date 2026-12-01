package com.jovx.api.partners.api;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.Test;

/** The tier raises the minimum points rate: regular 2%, bronze 4%, silver 6%, gold 8% (owner decision 2026-12-01). */
class PartnerTierTest {
  @Test
  void percentsAreTwoFourSixEight() {
    assertEquals(2, PartnerTier.REGULAR.pointsPercent());
    assertEquals(4, PartnerTier.BRONZE.pointsPercent());
    assertEquals(6, PartnerTier.SILVER.pointsPercent());
    assertEquals(8, PartnerTier.GOLD.pointsPercent());
  }

  @Test
  void onlyGoldSilverAndBronzeAreFeatured() {
    assertTrue(PartnerTier.GOLD.featured());
    assertTrue(PartnerTier.SILVER.featured());
    assertTrue(PartnerTier.BRONZE.featured());
    assertFalse(PartnerTier.REGULAR.featured());
  }

  @Test
  void minimumPointsRoundHalfUp() {
    assertEquals(247, PartnerTier.REGULAR.minimumPoints(12_345));
    assertEquals(494, PartnerTier.BRONZE.minimumPoints(12_345));
    assertEquals(741, PartnerTier.SILVER.minimumPoints(12_345));
    assertEquals(988, PartnerTier.GOLD.minimumPoints(12_345));
    assertEquals(1, PartnerTier.BRONZE.minimumPoints(25), "25 at 4% is exactly 1");
    assertEquals(0, PartnerTier.REGULAR.minimumPoints(24), "0.48 rounds down");
    assertEquals(1, PartnerTier.REGULAR.minimumPoints(25), "0.5 rounds up");
    assertEquals(8_000, PartnerTier.GOLD.minimumPoints(100_000));
  }

  @Test
  void theMemberGetsTheHigherOfWhatThePartnerSetAndTheTierMinimum() {
    assertEquals(800, PartnerTier.GOLD.earnedPoints(200, 10_000), "the tier lifts a low setting");
    assertEquals(1_500, PartnerTier.GOLD.earnedPoints(1_500, 10_000), "a generous partner keeps its figure");
    assertEquals(200, PartnerTier.REGULAR.earnedPoints(200, 10_000));
    assertEquals(800, PartnerTier.GOLD.earnedPoints(800, 10_000));
  }
}
