package com.jovx.api.membership.dto;

import com.jovx.api.membership.dto.MembershipDtos.PaymentRequest;
import com.jovx.api.membership.model.MembershipModels.PaymentMethod;
import com.jovx.api.membership.model.RenewalRequests.RenewalStatus;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class RenewalRequestDtos {
  private RenewalRequestDtos() {}

  /** A request as the member sees it. Price and duration are those of the plan when they asked. */
  public record RenewalRequestView(
      UUID id, RenewalStatus status, String planName, long priceAmount, String currency, int durationMonths,
      Instant previousExpiresAt, Instant requestedAt,
      @Schema(types = {"string", "null"}) Instant reviewedAt,
      @Schema(types = {"string", "null"}) String reviewNote,
      @Schema(types = {"string", "null"}) Instant newExpiresAt) {}

  /**
   * What renewing the member's own plan costs and gives today. previewExpiresAt is the end if approved now.
   * canRequest is false while a request is pending or the plan is no longer sold.
   */
  public record RenewalQuote(
      String planName, long priceAmount, String currency, int durationMonths, Instant expiresAt,
      Instant previewExpiresAt, boolean canRequest,
      @Schema(types = {"object", "null"}) RenewalRequestView request) {}

  /**
   * clientKey is generated once per request by the app; a retry with it returns the first result. The expected
   * values are what the member saw: a change answers 409 RENEWAL_QUOTE_CHANGED.
   */
  public record CreateRenewalRequest(
      @NotNull UUID clientKey, @NotNull Instant expectedExpiresAt, @NotNull @PositiveOrZero Long expectedPriceAmount) {}

  public record AdminRenewalRequestView(
      UUID id, RenewalStatus status, UUID memberId, String memberNumber, String memberName, String memberPhone,
      String planName, long priceAmount, String currency, int durationMonths, Instant previousExpiresAt,
      @Schema(description = "For a pending request: the end if approved now.", types = {"string", "null"})
      Instant previewExpiresAt,
      Instant requestedAt,
      @Schema(types = {"string", "null"}) Instant reviewedAt,
      @Schema(types = {"string", "null"}) String reviewedByName,
      @Schema(types = {"string", "null"}) String reviewNote,
      @Schema(types = {"string", "null"}) Instant newExpiresAt,
      @Schema(types = {"string", "null"}) PaymentMethod paymentMethod,
      @Schema(types = {"integer", "null"}) Long paidAmount) {}

  public record AdminRenewalRequestPage(List<AdminRenewalRequestView> items, boolean hasMore) {}

  /** Staff collected the payment; reference is the collection reference or a note. */
  public record ApproveRenewalRequest(@NotNull @Valid PaymentRequest payment) {}

  public record RejectRenewalRequest(@NotBlank @Size(min = 3, max = 500) String note) {}
}
