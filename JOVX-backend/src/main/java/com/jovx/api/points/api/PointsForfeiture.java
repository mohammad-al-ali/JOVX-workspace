package com.jovx.api.points.api;

import java.time.Instant;
import java.util.UUID;

/** Zeroes the points of a member who leaves for good. The caller owns the transaction. */
public interface PointsForfeiture {
  /**
   * Takes the whole balance with one ledger row (none when the balance is zero); earlier movements stay.
   *
   * @return the points forfeited
   */
  long forfeitAll(UUID memberAccount, UUID reference, Instant now);
}
