package com.jovx.api.membership.dto;

import com.jovx.api.membership.model.MembershipModels.*;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;

public final class MembershipDtos {
  private MembershipDtos() {}

  // ---- plans ----

  public record PlanRequest(
      @NotBlank @Size(max = 100) String name,
      @NotNull @PositiveOrZero Long priceAmount,
      @NotNull @Pattern(regexp = "[A-Z]{3}") String currency,
      @NotNull @Min(1) @Max(120) Integer durationMonths,
      @NotNull @Min(0) @Max(20) Integer familySlots,
      @NotNull Boolean active) {}

  public record PlanView(
      UUID id, String name, long priceAmount, String currency, int durationMonths, int familySlots, boolean active) {
    public static PlanView of(Plan p) {
      return new PlanView(p.id(), p.name(), p.priceAmount(), p.currency(), p.durationMonths(), p.familySlots(), p.active());
    }
  }

  // ---- cards ----

  public record CardBatchRequest(
      @NotBlank @Size(max = 100) String batchLabel,
      @NotEmpty @Size(max = 500) List<@NotNull @Size(max = 200) String> codes) {}

  public record CardBatchResult(int added, List<String> alreadyRegistered, List<String> invalid) {}

  public record CardView(
      UUID id, String code, String batchLabel, CardStatus status, UUID memberId, Instant registeredAt,
      Instant assignedAt, Instant suspendedAt) {
    public static CardView of(Card c) {
      return new CardView(c.id(), c.code(), c.batch(), c.status(), c.member(), c.registeredAt(), c.assignedAt(), c.suspendedAt());
    }
  }

  public record CardStock(Map<CardStatus, Long> counts, List<CardView> cards) {}

  // ---- members (administration) ----

  public record PaymentRequest(@NotNull PaymentMethod method, @Size(max = 200) String reference) {}

  /** requestId is generated once per form by the client; a retry returns the first result. */
  public record SellMembershipRequest(
      @NotNull UUID requestId,
      @NotBlank @Size(max = 200) String name,
      @NotBlank @Size(max = 64) String phone,
      @NotBlank @Size(max = 200) String cardCode,
      @Schema(description = "The recovery code printed with the card, as RC-XXXX-XXXX-XXXX; case, spaces,"
          + " dashes and the RC prefix are optional. The member resets a forgotten PIN with it. May be left out:"
          + " the member is then given a code when activating the account.")
      @Size(max = 64) String recoveryCode,
      @NotNull UUID planId,
      @Schema(description = "May be left out: the sale is then recorded as paid in cash.")
      @Valid PaymentRequest payment) {
    @Override
    public String toString() {
      return "SellMembershipRequest[redacted]";
    }
  }

  public record MemberIdentityRequest(
      @NotBlank @Size(max = 200) String name, @NotBlank @Size(max = 64) String phone) {
    @Override
    public String toString() {
      return "MemberIdentityRequest[redacted]";
    }
  }

  public record ReplaceCardRequest(
      @NotBlank @Size(max = 200) String cardCode,
      @Schema(description = "The recovery code printed with the new card. Left out, the member keeps the earlier one.")
      @Size(max = 64) String recoveryCode) {
    @Override
    public String toString() {
      return "ReplaceCardRequest[redacted]";
    }
  }

  public record RenewMembershipRequest(
      @NotNull UUID requestId, @NotNull UUID planId, @NotNull @Valid PaymentRequest payment) {}

  public record MembershipTermResult(UUID memberId, String memberNumber, Instant expiresAt, PaymentView payment) {}

  public record ResetPinRequest(@NotNull @Pattern(regexp = "[0-9]{6}") String pin) {
    @Override
    public String toString() {
      return "ResetPinRequest[redacted]";
    }
  }

  public record PaymentView(
      UUID id, PaymentKind kind, String planName, long amount, String currency, PaymentMethod method,
      String reference, Instant previousExpiresAt, Instant newExpiresAt, UUID recordedBy, String recordedByName,
      Instant createdAt) {}

  public record MemberSummary(
      UUID id, String memberNumber, String name, String phone, String planName, Instant expiresAt,
      MembershipState state, boolean claimed, CardStatus cardStatus) {}

  public record MemberDetail(
      UUID id, String memberNumber, String name, String phone, UUID planId, String planName,
      Instant startsAt, Instant expiresAt, MembershipState state, boolean claimed, CardView card,
      List<PaymentView> payments) {}

  // ---- member self-service ----

  /** recoveryCode is null when the account keeps the code printed with its card. */
  public record ClaimResult(
      @Schema(nullable = true, pattern = "^RC-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$",
          description = "Only for a membership sold before cards carried a recovery code: its first code,"
              + " shown once. Otherwise null: the member keeps the code printed with the card.")
      String recoveryCode) {
    @Override
    public String toString() {
      return "ClaimResult[redacted]";
    }
  }

  public record ClaimRequest(
      @NotBlank @Size(max = 200) String cardCode,
      @NotBlank @Size(max = 64) String phone,
      @NotNull @Pattern(regexp = "[0-9]{6}") String pin) {
    @Override
    public String toString() {
      return "ClaimRequest[redacted]";
    }
  }

  // ---- sign-in by the printed card ----

  public record CardStateRequest(@NotBlank @Size(max = 200) String cardCode) {
    @Override
    public String toString() {
      return "CardStateRequest[redacted]";
    }
  }

  /** UNKNOWN covers a malformed code, a code that is not in the table, a card without a member and a deleted account. */
  public record CardStateView(@NotNull CardSignInState state) {}

  public record CardLoginRequest(
      @NotBlank @Size(max = 200) String cardCode,
      @NotNull @Pattern(regexp = "[0-9]{6}") String pin) {
    @Override
    public String toString() {
      return "CardLoginRequest[redacted]";
    }
  }

  // ---- family accounts ----

  /** requestId is created once per "add" screen; a retried submit returns the first account. */
  public record CreateFamilyAccountRequest(
      @NotNull UUID requestId,
      @NotBlank @Size(max = 100) String name,
      @NotBlank @Size(max = 64) String phone,
      @NotNull @Pattern(regexp = "[0-9]{6}") String pin) {
    @Override
    public String toString() {
      return "CreateFamilyAccountRequest[redacted]";
    }
  }

  public record FamilyPinRequest(@NotNull @Pattern(regexp = "[0-9]{6}") String pin) {
    @Override
    public String toString() {
      return "FamilyPinRequest[redacted]";
    }
  }

  /**
   * The PIN is never returned: the holder who chose it hands it over. pointsEarned: the points this account's
   * own purchases credited to the holder's balance, cancelled sales excluded (0 without purchases).
   */
  public record FamilyAccountView(UUID id, String name, String phone, Instant createdAt, long pointsEarned) {
    @Override
    public String toString() {
      return "FamilyAccountView[id=" + id + ", redacted]";
    }
  }

  /** What staff may write when removing a family account; kept in the audit trail, never shown to the member. */
  public record RemoveFamilyAccountRequest(@Size(max = 300) String reason) {
    @Override
    public String toString() {
      return "RemoveFamilyAccountRequest[redacted]";
    }
  }

  /** slots: the family size of the holder's current plan. used: the accounts that take one now. */
  public record FamilyOverview(int slots, int used, List<FamilyAccountView> accounts) {}

  /**
   * The signed-in family account and the membership it uses. The holder is shown by name and member number
   * (which the holder can also sign in with), without phone or card code;
   * {@code state}, {@code expiresAt} and {@code daysRemaining} are the holder's term, and {@code canShowQr}
   * tells whether a QR code would be issued now (term running, card assigned and not suspended).
   * {@code pointsEarned}: the points this account's own purchases credited to the holder; the account never
   * sees the holder's balance.
   */
  public record FamilyProfile(
      UUID id, String name, String phone, Instant createdAt, String holderName, String holderMemberNumber,
      String planName, Instant expiresAt, MembershipState state, int daysRemaining, boolean canShowQr,
      long pointsEarned) {
    @Override
    public String toString() {
      return "FamilyProfile[id=" + id + ", redacted]";
    }
  }

  /** The member's own card; the full code never leaves the server. */
  public record MemberCardView(
      String maskedCode, CardStatus status, UUID id, @Schema(types = {"string", "null"}) Instant assignedAt) {}

  /**
   * The signed-in member's own account. {@code daysRemaining} follows {@code Terms.daysRemaining};
   * {@code familySlots} is the current value of the member's plan; {@code birthDate}, {@code avatarUrl}
   * and {@code claimedAt} may be null. {@code avatarUrl} is an absolute URL, or a path under this API when
   * the server stores files locally. {@code paidAmount} and {@code paidCurrency} are what the member's latest
   * payment (the sale or the latest renewal) recorded, in whole units of the currency: the amount really paid,
   * which may be 0 and may differ from the plan's price today; both null when no payment is recorded.
   */
  public record MemberProfile(
      UUID id, String memberNumber, String name, String planName, Instant startsAt, Instant expiresAt,
      MembershipState state, MemberCardView card, boolean canShowQr, String phone,
      @Schema(types = {"string", "null"}) LocalDate birthDate,
      @Schema(types = {"string", "null"}) String avatarUrl, String accountStatus, Instant accountCreatedAt,
      @Schema(types = {"string", "null"}) Instant claimedAt, int daysRemaining,
      UUID planId, int familySlots,
      @Schema(types = {"integer", "null"}) Long paidAmount,
      @Schema(types = {"string", "null"}) String paidCurrency) {
    @Override
    public String toString() {
      return "MemberProfile[id=" + id + ", redacted]";
    }
  }

  /** The picture just stored; same form as {@code MemberProfile.avatarUrl}. */
  public record AvatarView(@Schema(requiredMode = Schema.RequiredMode.REQUIRED) String avatarUrl) {}

  /** A calendar date as {@code yyyy-MM-dd}; null (or an omitted field) clears the stored one. */
  public record BirthDateRequest(@Pattern(regexp = "[0-9]{4}-[0-9]{2}-[0-9]{2}") String birthDate) {
    @Override
    public String toString() {
      return "BirthDateRequest[redacted]";
    }
  }

  public record ScanToken(String token, Instant expiresAt) {
    @Override
    public String toString() {
      return "ScanToken[redacted]";
    }
  }
}
