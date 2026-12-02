package com.jovx.api.partners.api;

import java.math.BigDecimal;
import java.math.RoundingMode;

/**
 * A partner's tier (owner decisions 2026-12-01). The tier raises the MINIMUM points a member earns:
 * regular 2%, bronze 4%, silver 6%, gold 8% of the price before discount. A partner that set more points
 * on a product keeps its higher figure, so the member gets {@link #earnedPoints(long, long)}.
 *
 * <p>{@code REGULAR} is also what a partner with no tier, or with an expired one, is.
 */
public enum PartnerTier {
  GOLD(8),
  SILVER(6),
  BRONZE(4),
  REGULAR(2);

  private final int percent;

  PartnerTier(int percent) {
    this.percent = percent;
  }

  /** Minimum points as a percentage of the amount before discount. */
  public int pointsPercent() {
    return percent;
  }

  /** Gold, silver and bronze partners are the featured ones. */
  public boolean featured() {
    return this != REGULAR;
  }

  /** The least points a sale of {@code amount} earns at this tier, rounded half up (12,345 at 2% is 247). */
  public long minimumPoints(long amount) {
    return BigDecimal.valueOf(amount).multiply(BigDecimal.valueOf(percent))
        .divide(BigDecimal.valueOf(100), 0, RoundingMode.HALF_UP).longValueExact();
  }

  /** What the member earns: the points the partner set, or this tier's minimum when that is more. */
  public long earnedPoints(long setPoints, long amount) {
    return Math.max(setPoints, minimumPoints(amount));
  }
}
