package com.jovx.api.membership.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import java.time.Instant;
import java.util.UUID;

public final class OfflineCodeDtos {
  private OfflineCodeDtos() {}

  public record EnrolDeviceRequest(
      @Schema(description = "A random id the app makes once per installation and keeps out of backups. A value"
          + " the account did not use last time means a new phone: the account is then notified.")
      @NotNull UUID installationId) {}

  public record DeviceContactRequest(
      @Schema(description = "The deviceId the enrolment answered.", example = "0011223344556677")
      @NotNull @Pattern(regexp = "[0-9a-f]{16}") String deviceId) {}

  /** The only answer that ever carries the secret. */
  public record EnrolledDevice(
      @Schema(description = "16 lowercase hex characters: the 8 bytes that start every code of this phone.")
      String deviceId,
      @Schema(description = "32 random bytes in unpadded base64url. Answered once; keep it in Keystore-backed"
          + " storage and out of backups.")
      String secret,
      @Schema(description = "Length of one time step in seconds: step = floor(Unix seconds / stepSeconds).")
      int stepSeconds,
      @Schema(description = "The server's clock now; the app corrects its own clock by the difference.")
      Instant serverTime,
      @Schema(description = "Codes stop working at this moment unless the phone reports again before it: 7 days"
          + " from now, or the end of the membership when that is earlier.")
      Instant expiresAt) {
    @Override
    public String toString() {
      return "EnrolledDevice[redacted]";
    }
  }

  public record DeviceStatus(String deviceId, int stepSeconds, Instant serverTime, Instant expiresAt) {}
}
