package com.jovx.api.memberlocation.dto;

import com.jovx.api.memberlocation.model.LocationAggregate;
import com.jovx.api.memberlocation.model.LocationModels.SavedLocation;
import com.jovx.api.memberlocation.model.ReportSnapshot;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import java.time.Instant;
import java.util.List;
import tools.jackson.databind.annotation.JsonDeserialize;

public final class LocationDtos {
  private LocationDtos() {}

  /**
   * The ranges are checked by the service, not by annotations: a validation failure reports the value it
   * rejected, and a coordinate must not appear in any error.
   */
  @Schema(requiredProperties = {"latitude", "longitude", "accuracyMeters", "capturedAt", "consent"})
  public record SaveLocationRequest(
      @NotNull @Schema(description = "Degrees, -90 to 90") Double latitude,
      @NotNull @Schema(description = "Degrees, -180 to 180") Double longitude,
      @NotNull @Schema(description = "Radius of uncertainty in metres, above 0 and at most 10000") Double accuracyMeters,
      @NotNull @Schema(description = "When the phone measured the position (UTC)") Instant capturedAt,
      @JsonDeserialize(using = JsonBooleanOnly.class)
      @Schema(description = "Must be the JSON value true: the member agreed to save this position")
      Boolean consent) {
    @Override
    public String toString() {
      return "SaveLocationRequest[redacted]";
    }
  }

  /**
   * That a position is saved, and when. The coordinates are deliberately absent: whoever can sign in as the
   * member, an administrator who reset the PIN included, must not learn where the member was.
   */
  @Schema(requiredProperties = {"accuracyMeters", "capturedAt", "savedAt"})
  public record SavedLocationView(int accuracyMeters, Instant capturedAt, Instant savedAt) {

    public static SavedLocationView of(SavedLocation l) {
      return new SavedLocationView(l.accuracyMeters(), l.capturedAt(), l.savedAt());
    }
  }

  /** {@code location} is null when nothing is saved. */
  @Schema(requiredProperties = {"location"})
  public record MemberLocationView(SavedLocationView location) {
    public static MemberLocationView of(SavedLocation saved) {
      return new MemberLocationView(SavedLocationView.of(saved));
    }
  }

  /** A grid square named by its south-west corner; it reaches {@code cellSizeDegrees} north and east. */
  @Schema(requiredProperties = {"southLatitude", "westLongitude", "memberCount"})
  public record LocationCellView(double southLatitude, double westLongitude, int memberCount) {}

  /**
   * The counts as they were at {@code generatedAt}; one report is taken per Damascus day. Every count is
   * rounded down to a multiple of {@code countGranularity}. {@code suppressedMemberCount} covers, together
   * and rounded the same way, the members of squares too small to list.
   */
  @Schema(requiredProperties = {"generatedAt", "cellSizeDegrees", "minimumCellCount", "countGranularity", "cells",
      "suppressedMemberCount"})
  public record MemberLocationReportView(
      Instant generatedAt,
      double cellSizeDegrees,
      int minimumCellCount,
      int countGranularity,
      List<LocationCellView> cells,
      int suppressedMemberCount) {

    public static MemberLocationReportView of(ReportSnapshot snapshot) {
      var aggregate = snapshot.aggregate();
      var cells = aggregate.areas().stream()
          .map(c -> new LocationCellView(c.area().southLatitude().doubleValue(),
              c.area().westLongitude().doubleValue(), c.members()))
          .toList();
      return new MemberLocationReportView(snapshot.generatedAt(), LocationAggregate.CELL_DEGREES.doubleValue(),
          LocationAggregate.MINIMUM, LocationAggregate.GRANULARITY, cells, aggregate.suppressedMembers());
    }
  }
}
