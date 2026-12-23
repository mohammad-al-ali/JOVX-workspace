package com.jovx.api.ads.model;

import java.time.Instant;
import java.util.UUID;

/** The single promo banner of the points page and the points store page (owner decisions 2026-12-20). */
public final class PointsBannerModels {
  private PointsBannerModels() {}

  /** The one stored banner. Before the first save it is empty and off. imageKey and updatedBy may be null. */
  public record PointsBanner(String title, String text, String imageKey, boolean enabled, Instant updatedAt,
      UUID updatedBy) {
    /** Shown to members: switched on and written (the database refuses an enabled banner without both texts). */
    public boolean visible() {
      return enabled && !title.isBlank() && !text.isBlank();
    }
  }
}
