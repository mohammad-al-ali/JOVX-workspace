package com.jovx.api.memberlocation.model;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

/** Nothing here prints a coordinate: every {@code toString} that could is replaced. */
public final class LocationModels {
  private LocationModels() {}

  /** Stored decimals of a degree, about 11 metres: what a phone measures, and nothing finer. */
  public static final int DECIMALS = 4;
  /** A network fix may be a few kilometres off; beyond this it says too little about an area to count. */
  public static final int MAX_ACCURACY_METERS = 10_000;
  /** The app sends the position right after the member agrees; this covers a slow network and retries. */
  public static final Duration MAX_CAPTURE_AGE = Duration.ofMinutes(10);
  /** How far the phone's clock may run ahead of the server's. */
  public static final Duration MAX_CLOCK_SKEW = Duration.ofMinutes(2);
  /** Saves that change the stored position, per member in each window. */
  public static final int MAX_SAVES = 10;
  /** Every save and removal request of a member in each window, whatever its outcome. */
  public static final int MAX_REQUESTS = 60;
  public static final Duration SAVE_WINDOW = Duration.ofHours(1);

  /** What is read back about a saved position: everything but where it is. */
  public record SavedLocation(int accuracyMeters, Instant capturedAt, Instant savedAt) {}

  /** A position on its way into storage; it is never read back. */
  public record Location(UUID member, BigDecimal latitude, BigDecimal longitude, int accuracyMeters,
      Instant capturedAt, Instant savedAt) {

    /** A measurement as it is stored: rounded coordinates, whole metres rounded up, microseconds. */
    public static Location measured(UUID member, double latitude, double longitude, double accuracyMeters,
        Instant capturedAt, Instant savedAt) {
      return new Location(member, degrees(latitude), degrees(longitude), (int) Math.ceil(accuracyMeters),
          capturedAt.truncatedTo(ChronoUnit.MICROS), savedAt.truncatedTo(ChronoUnit.MICROS));
    }

    public SavedLocation saved() {
      return new SavedLocation(accuracyMeters, capturedAt, savedAt);
    }

    private static BigDecimal degrees(double value) {
      return BigDecimal.valueOf(value).setScale(DECIMALS, RoundingMode.HALF_UP);
    }

    @Override
    public String toString() {
      return "Location[redacted]";
    }
  }
}
