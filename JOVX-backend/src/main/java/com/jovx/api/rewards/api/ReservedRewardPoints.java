package com.jovx.api.rewards.api;

import java.util.Map;
import java.util.UUID;

/** Points members paid for reservations not handed over yet, for reporting. Authorization belongs to the caller. */
public interface ReservedRewardPoints {
  /** Member account to the points of its READY reservations. */
  Map<UUID, Long> byMember();
}
