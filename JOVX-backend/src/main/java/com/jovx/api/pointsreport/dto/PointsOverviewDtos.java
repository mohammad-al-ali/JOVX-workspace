package com.jovx.api.pointsreport.dto;

import java.util.List;
import java.util.UUID;

public final class PointsOverviewDtos {
  private PointsOverviewDtos() {}

  public enum PointsHolderKind { PARTNER, MEMBER }

  /** Why a holder's balance can or cannot be used now. */
  public enum PointsHolderState { ACTIVE, PARTNER_STOPPED, MEMBERSHIP_ENDED, MEMBER_STOPPED }

  /**
   * active: usable now. frozen: not usable now — the balance of a holder who cannot use it, a partner's points
   * waiting for a refund decision, or a member's points paid for a reward not handed over yet.
   */
  public record PointsAmounts(long total, long active, long frozen) {
    public static PointsAmounts of(long active, long frozen) {
      return new PointsAmounts(active + frozen, active, frozen);
    }
  }

  /** memberNumber: null for a partner and for a deleted member. */
  public record PointsHolder(PointsHolderKind kind, UUID id, String name, String memberNumber, PointsHolderState state, PointsAmounts points) {}

  /** holders: everyone who holds points now, most points first. */
  public record PointsOverview(PointsAmounts all, PointsAmounts partners, PointsAmounts members, List<PointsHolder> holders) {}
}
