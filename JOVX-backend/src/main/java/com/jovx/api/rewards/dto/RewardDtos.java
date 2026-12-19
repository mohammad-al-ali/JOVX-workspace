package com.jovx.api.rewards.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * Wire types of the points store. Enumerations travel as text and are checked by the services. Nullable fields are
 * left out of the required lists: the shared Dart client drops null values, so a required nullable key would be
 * missing and refused.
 */
public final class RewardDtos {
  private RewardDtos() {}

  /** Generous transport bounds; the exact limits are checked by the services once the text is trimmed. */
  static final int MAX_NAME_AS_SENT = 400, MAX_DESCRIPTION_AS_SENT = 4000, MAX_PLACE_AS_SENT = 1200,
      MAX_REASON_AS_SENT = 1200;

  // ---- public ----

  /** One product members and guests can see: published and with at least one piece left. */
  @Schema(requiredProperties = {"id", "name", "pointsPrice", "pickupPlace", "pickupMonths"})
  public record PublicRewardProduct(
      UUID id,
      String name,
      @Schema(types = {"string", "null"}) String description,
      @Schema(types = {"string", "null"}) String imageUrl,
      @Schema(description = "Price in points") long pointsPrice,
      @Schema(description = "Where the piece is collected (free text set by administration)") String pickupPlace,
      @Schema(description = "Months a reservation stays collectable, counted from the day it is made") int pickupMonths) {}

  @Schema(requiredProperties = {"items", "total", "offset", "limit"})
  public record PublicRewardPage(List<PublicRewardProduct> items, int total, int offset, int limit) {}

  // ---- member ----

  /** requestId: made by the app once per reservation; a retry with it returns the reservation already made. */
  public record ReserveRequest(@NotNull UUID requestId, @NotNull UUID productId) {}

  /**
   * The member's own reservation. productName, pointsPaid, pickupPlace, lastDay and expiresAt are frozen at the
   * moment of reserving. lastDay is the last Damascus day to collect; the reservation expires when that day ends.
   */
  @Schema(requiredProperties = {"id", "status", "productId", "productName", "pointsPaid", "pickupPlace", "reservedAt",
      "lastDay", "expiresAt"})
  public record RewardReservationView(
      UUID id,
      @Schema(allowableValues = {"READY", "DELIVERED", "EXPIRED", "CANCELLED"}) String status,
      UUID productId,
      String productName,
      @Schema(types = {"string", "null"}) String imageUrl,
      long pointsPaid,
      String pickupPlace,
      Instant reservedAt,
      @Schema(type = "string", format = "date") LocalDate lastDay,
      Instant expiresAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant deliveredAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant expiredAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant cancelledAt) {}

  @Schema(requiredProperties = {"items", "total", "offset", "limit"})
  public record RewardReservationPage(List<RewardReservationView> items, int total, int offset, int limit) {}

  // ---- administration: products ----

  /**
   * requestId: made by the admin app once per creation; a retry with it returns the product already made.
   * pickupMonths: omitted means 3.
   */
  public record CreateRewardProductRequest(
      @NotNull UUID requestId,
      @NotBlank @Size(max = MAX_NAME_AS_SENT) String name,
      @Size(max = MAX_DESCRIPTION_AS_SENT) String description,
      @NotNull @Min(1) @Max(1_000_000_000) Long pointsPrice,
      @NotNull @Min(0) @Max(1_000_000) Integer stock,
      @NotBlank @Size(max = MAX_PLACE_AS_SENT) String pickupPlace,
      @Min(1) @Max(60) Integer pickupMonths,
      @NotBlank @Size(max = 16) @Schema(allowableValues = {"PUBLISHED", "HIDDEN"}) String visibility) {}

  /** Replaces every editable field except the image and the visibility, which have their own calls. */
  public record UpdateRewardProductRequest(
      @NotBlank @Size(max = MAX_NAME_AS_SENT) String name,
      @Size(max = MAX_DESCRIPTION_AS_SENT) String description,
      @NotNull @Min(1) @Max(1_000_000_000) Long pointsPrice,
      @NotNull @Min(0) @Max(1_000_000) Integer stock,
      @NotBlank @Size(max = MAX_PLACE_AS_SENT) String pickupPlace,
      @NotNull @Min(1) @Max(60) Integer pickupMonths) {}

  public record RewardVisibilityRequest(
      @NotBlank @Size(max = 16) @Schema(allowableValues = {"PUBLISHED", "HIDDEN"}) String visibility) {}

  /** stock: the quantity still available to reserve. */
  @Schema(requiredProperties = {"id", "name", "pointsPrice", "stock", "pickupPlace", "pickupMonths", "visibility",
      "shown", "createdBy", "createdAt", "updatedAt"})
  public record AdminRewardProductView(
      UUID id,
      String name,
      @Schema(types = {"string", "null"}) String description,
      @Schema(types = {"string", "null"}) String imageUrl,
      long pointsPrice,
      int stock,
      String pickupPlace,
      int pickupMonths,
      @Schema(allowableValues = {"PUBLISHED", "HIDDEN"}) String visibility,
      @Schema(description = "True when members can see it now: published and with a piece left") boolean shown,
      UUID createdBy,
      Instant createdAt,
      Instant updatedAt) {}

  @Schema(requiredProperties = {"items", "total", "offset", "limit"})
  public record AdminRewardProductPage(List<AdminRewardProductView> items, int total, int offset, int limit) {}

  // ---- administration: reservations and hand-over ----

  /**
   * One reservation as administration sees it. memberNumber and memberName are empty for a deleted account;
   * deliveredBy* and cancelledBy* name the staff account (cancelledBy* are empty when the system closed the
   * reservation because the member's account was deleted). cancelReason is administration's own text.
   */
  @Schema(requiredProperties = {"id", "status", "productId", "productName", "pointsPaid", "pickupPlace", "reservedAt",
      "lastDay", "expiresAt", "memberAccountId"})
  public record AdminReservationView(
      UUID id,
      @Schema(allowableValues = {"READY", "DELIVERED", "EXPIRED", "CANCELLED"}) String status,
      UUID productId,
      String productName,
      long pointsPaid,
      String pickupPlace,
      Instant reservedAt,
      @Schema(type = "string", format = "date") LocalDate lastDay,
      Instant expiresAt,
      UUID memberAccountId,
      @Schema(types = {"string", "null"}) String memberNumber,
      @Schema(types = {"string", "null"}) String memberName,
      @Schema(types = {"string", "null"}, format = "date-time") Instant deliveredAt,
      @Schema(types = {"string", "null"}, format = "uuid") UUID deliveredById,
      @Schema(types = {"string", "null"}) String deliveredByName,
      @Schema(types = {"string", "null"}, allowableValues = {"QR", "CARD"}) String deliveryMethod,
      @Schema(types = {"string", "null"}, format = "date-time") Instant expiredAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant cancelledAt,
      @Schema(types = {"string", "null"}, format = "uuid") UUID cancelledById,
      @Schema(types = {"string", "null"}) String cancelledByName,
      @Schema(types = {"string", "null"}) String cancelReason) {}

  @Schema(requiredProperties = {"items", "total", "offset", "limit"})
  public record AdminReservationPage(List<AdminReservationView> items, int total, int offset, int limit) {}

  /** reason: why administration cancels (required, 1 to 300 characters once trimmed). */
  public record CancelReservationRequest(@NotBlank @Size(max = MAX_REASON_AS_SENT) String reason) {}

  /** code: what the scanner read: the member app's code (JX2. or JX3.) or the printed card's code. */
  public record PickupScanRequest(@NotBlank @Size(max = 600) String code) {}

  @Schema(requiredProperties = {"name", "maskedCard"})
  public record PickupMemberView(String name, @Schema(types = {"string", "null"}) String memberNumber,
      String maskedCard) {}

  @Schema(requiredProperties = {"id", "productName", "pointsPaid", "pickupPlace", "reservedAt", "lastDay", "expiresAt"})
  public record PickupReservationView(
      UUID id,
      String productName,
      long pointsPaid,
      String pickupPlace,
      Instant reservedAt,
      @Schema(type = "string", format = "date") LocalDate lastDay,
      Instant expiresAt) {}

  /** The scanned member and the READY reservations that can be collected now; scanId is what each delivery carries. */
  @Schema(requiredProperties = {"scanId", "method", "expiresAt", "member", "reservations"})
  public record PickupScanView(
      UUID scanId,
      @Schema(allowableValues = {"QR", "CARD"}) String method,
      Instant expiresAt,
      PickupMemberView member,
      List<PickupReservationView> reservations) {}

  public record DeliverRequest(@NotNull UUID reservationId) {}
}
