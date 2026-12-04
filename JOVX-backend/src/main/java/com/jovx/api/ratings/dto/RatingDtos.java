package com.jovx.api.ratings.dto;

import com.jovx.api.ratings.model.RatingModels;
import com.jovx.api.ratings.model.RatingModels.Status;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class RatingDtos {
  private RatingDtos() {}

  // ---- member ----

  /**
   * stars 1 to 5 (otherwise INVALID_STARS, also when missing). reasonId: an active reason of GET
   * /api/v1/public/rating-reasons; required for 3 stars or fewer, optional for 4 or 5.
   */
  @Schema(requiredProperties = {"stars"})
  public record RateRequest(
      @Schema(minimum = "1", maximum = "5") Integer stars,
      @Schema(types = {"string", "null"}, format = "uuid") UUID reasonId) {}

  /**
   * The signed-in account's own rating of a partner. reasonId and reasonLabel are null without a reason. hidden: true
   * while administration hides the rating (it then counts nowhere); a change keeps it hidden.
   */
  @Schema(requiredProperties = {"partnerId", "stars", "reasonId", "reasonLabel", "hidden", "createdAt", "updatedAt"})
  public record MemberRatingView(
      UUID partnerId,
      int stars,
      @Schema(types = {"string", "null"}, format = "uuid") UUID reasonId,
      @Schema(types = {"string", "null"}) String reasonLabel,
      boolean hidden,
      Instant createdAt,
      Instant updatedAt) {}

  // ---- public and partner ----

  /** How many visible ratings gave this number of stars. */
  @Schema(requiredProperties = {"stars", "count"})
  public record StarCount(int stars, int count) {}

  /** memberName is the rater's name; reasonLabel is null without a reason; updatedAt is the rater's latest change. */
  @Schema(requiredProperties = {"memberName", "stars", "reasonLabel", "updatedAt"})
  public record PublicRatingItem(
      String memberName,
      int stars,
      @Schema(types = {"string", "null"}) String reasonLabel,
      Instant updatedAt) {}

  /**
   * One partner's visible ratings. average: stars to one decimal place (half up), null while count is 0.
   * distribution: always five entries, stars 1 to 5 in that order. items: newest change first, a page of them.
   */
  @Schema(requiredProperties = {"partnerId", "average", "count", "distribution", "offset", "limit", "items"})
  public record PartnerRatingPage(
      UUID partnerId,
      @Schema(types = {"number", "null"}) BigDecimal average,
      int count,
      List<StarCount> distribution,
      int offset,
      int limit,
      List<PublicRatingItem> items) {}

  /** A reason a member may choose, in display order. */
  @Schema(requiredProperties = {"id", "label"})
  public record PublicRatingReason(UUID id, String label) {}

  // ---- administration ----

  /**
   * Any rating, hidden ones included. partnerName and memberName are null when the partner or the account cannot be
   * read any more. The hidden fields are set only while status is HIDDEN.
   */
  @Schema(requiredProperties = {"id", "partnerId", "partnerName", "accountId", "memberName", "stars", "reasonId",
      "reasonLabel", "status", "hiddenReason", "hiddenBy", "hiddenAt", "createdAt", "updatedAt"})
  public record AdminRatingView(
      UUID id,
      UUID partnerId,
      @Schema(types = {"string", "null"}) String partnerName,
      UUID accountId,
      @Schema(types = {"string", "null"}) String memberName,
      int stars,
      @Schema(types = {"string", "null"}, format = "uuid") UUID reasonId,
      @Schema(types = {"string", "null"}) String reasonLabel,
      Status status,
      @Schema(types = {"string", "null"}) String hiddenReason,
      @Schema(types = {"string", "null"}, format = "uuid") UUID hiddenBy,
      @Schema(types = {"string", "null"}, format = "date-time") Instant hiddenAt,
      Instant createdAt,
      Instant updatedAt) {}

  @Schema(requiredProperties = {"total", "offset", "limit", "items"})
  public record AdminRatingPage(long total, int offset, int limit, List<AdminRatingView> items) {}

  /** Why administration hides the rating: one line, at most 200 characters once trimmed. */
  public record HideRatingRequest(@NotBlank @Size(max = 4 * RatingModels.MAX_HIDE_REASON) String reason) {}

  @Schema(requiredProperties = {"id", "label", "active", "sortOrder"})
  public record RatingReasonView(UUID id, String label, boolean active, int sortOrder) {}

  /**
   * Every reason id exactly once (switched-off ones included), in the new display order; sortOrder becomes 10, 20,
   * 30... in that order.
   */
  public record ReorderRatingReasonsRequest(@NotNull @Size(max = 200) List<@NotNull UUID> ids) {}

  /**
   * label: one line, at most 60 characters once trimmed. sortOrder 0 to 10000; without it the reason goes after the
   * last one.
   */
  public record CreateRatingReasonRequest(
      @NotBlank @Size(max = 4 * RatingModels.MAX_LABEL) String label,
      @Schema(types = {"integer", "null"}, format = "int32") @Min(0) @Max(RatingModels.MAX_SORT_ORDER) Integer sortOrder) {}

  /** Every field is required: the reason is stored as sent. */
  public record UpdateRatingReasonRequest(
      @NotBlank @Size(max = 4 * RatingModels.MAX_LABEL) String label,
      @NotNull Boolean active,
      @NotNull @Min(0) @Max(RatingModels.MAX_SORT_ORDER) Integer sortOrder) {}
}
