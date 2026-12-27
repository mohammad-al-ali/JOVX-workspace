package com.jovx.api.points.api;

import java.util.Map;
import java.util.UUID;

/** Members' point balances, for reporting. Authorization belongs to the caller. */
public interface PointsBalances {
  /** Member account to balance, only accounts that hold points. */
  Map<UUID, Long> positive();
}
