package com.jovx.api.ads.model;

import com.jovx.api.ads.model.PointsBannerModels.Audience;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;

/** Ad spaces domain types. No storage or transport types here. */
public final class AdModels {
  private AdModels() {}

  /** The fixed places in the member app (owner decision 2026-12-04). */
  public enum Placement {
    /** Home page, top: shown as a carousel. */
    HOME_TOP,
    /** Partners page, between partner cards: one at a time. */
    PARTNERS_LIST,
    /** Store page, top: one at a time. */
    STORE_TOP,
    /** The points page and the points store, top: one at a time (owner, 2026-12-27). */
    POINTS_TOP;

    /** Empty for null, blank or unknown text; exact upper-case names only. */
    public static Optional<Placement> parse(String text) {
      if (text == null) return Optional.empty();
      for (var p : values()) if (p.name().equals(text.strip())) return Optional.of(p);
      return Optional.empty();
    }
  }

  public enum CampaignStatus {
    ACTIVE, PAUSED, ARCHIVED;

    public static Optional<CampaignStatus> parse(String text) {
      if (text == null) return Optional.empty();
      for (var s : values()) if (s.name().equals(text.strip())) return Optional.of(s);
      return Optional.empty();
    }
  }

  /** Where a tap leads. No external links. */
  public enum DestinationType {
    PARTNER, PRODUCT, NONE;

    public static Optional<DestinationType> parse(String text) {
      if (text == null) return Optional.empty();
      for (var d : values()) if (d.name().equals(text.strip())) return Optional.of(d);
      return Optional.empty();
    }
  }

  public enum EventType {
    VIEW, CLICK;

    public static Optional<EventType> parse(String text) {
      if (text == null) return Optional.empty();
      for (var e : values()) if (e.name().equals(text.strip())) return Optional.of(e);
      return Optional.empty();
    }
  }

  /**
   * One campaign. imageKey is null until the first upload. destinationId is null exactly when the type is NONE.
   * startsAt inclusive, endsAt exclusive (UTC).
   */
  public record Campaign(
      UUID id,
      UUID requestId,
      String title,
      String subtitle,
      String imageKey,
      DestinationType destinationType,
      UUID destinationId,
      Instant startsAt,
      Instant endsAt,
      int priority,
      CampaignStatus status,
      Set<Placement> placements,
      UUID createdBy,
      Instant createdAt,
      Instant updatedAt) {
    public Campaign {
      placements = placements == null ? Set.of() : Collections.unmodifiableSet(EnumSet.copyOf(
          placements.isEmpty() ? EnumSet.noneOf(Placement.class) : placements));
    }
  }

  /** What administration sets on a campaign, already checked by {@link AdRules}. */
  public record CampaignDraft(
      String title,
      String subtitle,
      DestinationType destinationType,
      UUID destinationId,
      Set<Placement> placements,
      Instant startsAt,
      Instant endsAt,
      int priority) {}

  /** audience is ALL for every place but {@link Placement#POINTS_TOP}, the only one that may narrow it. */
  public record PlacementState(Placement code, boolean enabled, Audience audience, Instant updatedAt,
      int campaignsInForce) {}

  /** Counts of one campaign in one place on one Damascus day. */
  public record DailyCount(LocalDate day, Placement placement, long views, long clicks) {}

  /** A page of campaigns for administration. */
  public record CampaignPage(List<Campaign> items, int total) {}
}
