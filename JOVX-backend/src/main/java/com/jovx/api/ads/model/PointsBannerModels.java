package com.jovx.api.ads.model;

import java.time.Instant;
import java.util.Arrays;
import java.util.Optional;
import java.util.UUID;

/** The single promo banner of the points page and the points store page (owner decisions 2026-12-20). */
public final class PointsBannerModels {
  private PointsBannerModels() {}

  /** Who sees the banner while it is on (owner decision 2026-12-25). The database holds the same names. */
  public enum Audience {
    ALL, HOLDER, FAMILY;

    /** The audience of that exact name, or empty. */
    public static Optional<Audience> of(String name) {
      return Arrays.stream(values()).filter(a -> a.name().equals(name)).findFirst();
    }

    public boolean includes(boolean familyMember) {
      return this == ALL || (this == FAMILY) == familyMember;
    }
  }

  /** The one stored banner. Before the first save it is empty, off and for everyone. imageKey and updatedBy may be null. */
  public record PointsBanner(String title, String text, String imageKey, boolean enabled, Audience audience,
      Instant updatedAt, UUID updatedBy) {
    /** Shown to its audience: switched on and written (the database refuses an enabled banner without both texts). */
    public boolean visible() {
      return enabled && !title.isBlank() && !text.isBlank();
    }

    public boolean visibleTo(boolean familyMember) {
      return visible() && audience.includes(familyMember);
    }
  }
}
