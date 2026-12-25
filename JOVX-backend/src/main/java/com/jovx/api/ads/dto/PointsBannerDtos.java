package com.jovx.api.ads.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.UUID;

/** Wire types of the points banner. The exact limits (60 and 140 characters once trimmed) are checked by the service. */
public final class PointsBannerDtos {
  private PointsBannerDtos() {}

  static final int MAX_AS_SENT = 400;

  /** What the member app shows. When visible is false the other fields are null and the app hides the place. */
  // Nullable fields are left out of the required list: the shared Dart client drops null values.
  @Schema(requiredProperties = {"visible"})
  public record MemberPointsBanner(
      boolean visible,
      @Schema(types = {"string", "null"}) String title,
      @Schema(types = {"string", "null"}) String text,
      @Schema(types = {"string", "null"}) String imageUrl) {}

  /** Replaces the texts, the switch and the audience (left out or null: unchanged); the image has its own calls. */
  public record SavePointsBannerRequest(
      @Size(max = MAX_AS_SENT) String title,
      @Size(max = MAX_AS_SENT) String text,
      @NotNull Boolean enabled,
      @Size(max = 16) @Schema(allowableValues = {"ALL", "HOLDER", "FAMILY"}) String audience) {}

  /**
   * What administration edits: title and text are empty strings until the first save. audience is always sent, but not
   * listed as required: the Admin app must also read a server that does not know it yet.
   */
  @Schema(requiredProperties = {"title", "text", "enabled", "visible", "updatedAt"})
  public record AdminPointsBanner(
      String title,
      String text,
      @Schema(types = {"string", "null"}) String imageUrl,
      boolean enabled,
      @Schema(allowableValues = {"ALL", "HOLDER", "FAMILY"}) String audience,
      boolean visible,
      Instant updatedAt,
      @Schema(types = {"string", "null"}, format = "uuid") UUID updatedBy) {}
}
