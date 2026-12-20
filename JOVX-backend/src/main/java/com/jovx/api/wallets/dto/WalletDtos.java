package com.jovx.api.wallets.dto;

import com.jovx.api.wallets.model.WalletModels.*;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.*;

public final class WalletDtos {
  private WalletDtos() {}

  /** requestId is generated once per form; a retried submit returns the first request. */
  public record TopupRequest(
      @NotNull UUID requestId,
      @NotNull @Positive Long amount,
      @NotNull PaymentMethod method,
      @Size(max = 200) String reference,
      @Size(max = 500) String note) {}

  /** method/reference: how the partner wants the money returned. */
  public record RefundRequest(
      @NotNull UUID requestId,
      @NotNull @Positive Long amount,
      @NotNull PaymentMethod method,
      @Size(max = 200) String reference,
      @Size(max = 500) String note) {}

  /** For a refund the administration records how the money was paid out. */
  public record ApproveRequest(PaymentMethod payoutMethod, @Size(max = 200) String payoutReference) {}

  public record RejectRequest(@NotBlank @Size(max = 500) String reason) {}

  public record SettingsRequest(
      @NotNull @Positive Long minTopup, @NotNull @Positive Long maxTopup, @NotNull @PositiveOrZero Long lowBalanceThreshold) {}

  public record RequestView(
      UUID id, UUID partnerId, String partnerName, RequestKind kind, long amount, PaymentMethod method,
      String reference, String note, RequestStatus status, Instant createdAt, Instant decidedAt,
      String decisionReason, PaymentMethod payoutMethod, String payoutReference) {
    public static RequestView of(WalletRequest q, String partnerName) {
      return new RequestView(q.id(), q.partnerId(), partnerName, q.kind(), q.amount(), q.method(), q.reference(),
          q.note(), q.status(), q.createdAt(), q.decidedAt(), q.decisionReason(), q.payoutMethod(), q.payoutReference());
    }
  }

  public record LedgerView(long delta, long balanceAfter, LedgerKind kind, Instant createdAt) {
    public static LedgerView of(LedgerEntry e) {
      return new LedgerView(e.delta(), e.balanceAfter(), e.kind(), e.createdAt());
    }
  }

  /**
   * frozen: the partner is not ACTIVE, so no top-up and (later) no sales (decisions 22, 36). topupWhatsappPhone is
   * the administration's top-up WhatsApp number in E.164 (owner decision 2026-12-20), null while none is set; it is
   * filled on {@code GET /partner/wallet} only and is always null on the administration's {@code GET /admin/wallets/{partnerId}}.
   */
  public record WalletView(
      UUID partnerId, String partnerName, String partnerStatus, boolean frozen, long balance, long held,
      long lowBalanceThreshold, boolean low, long minTopup, long maxTopup, boolean canRequestTopup,
      boolean canRequestRefund, List<LedgerView> ledger, List<RequestView> requests,
      @io.swagger.v3.oas.annotations.media.Schema(types = {"string", "null"}) String topupWhatsappPhone) {}

  /** The WhatsApp number the administration answers top-up requests on, E.164; null while none is set. */
  public record TopupContactView(@io.swagger.v3.oas.annotations.media.Schema(types = {"string", "null"}) String whatsappPhone) {}

  /** Null or blank clears the number (the partner app then hides the WhatsApp step). */
  public record TopupContactRequest(
      @io.swagger.v3.oas.annotations.media.Schema(types = {"string", "null"},
          description = "With a country code (+ or 00), or a Syrian number without one; null or blank clears it")
      @Size(max = 64) String whatsappPhone) {}

  /**
   * Decision 35: per partner for a Damascus date range. bought = approved top-ups (requested or direct);
   * granted = sale points given to members, net of cancelled sales; refunded = approved refunds paid
   * out; balance/held are current.
   */
  public record PointsReportRow(
      UUID partnerId, String partnerName, String partnerStatus, long bought, long granted, long refunded,
      long balance, long held) {}

  public record PointsReport(java.time.LocalDate from, java.time.LocalDate to, List<PointsReportRow> rows,
      long bought, long granted, long refunded, long balance, long held) {}

  public record WalletSummary(
      UUID partnerId, String partnerName, String partnerStatus, long balance, long held, boolean low, int pendingRequests) {}

  public record SettingsView(long minTopup, long maxTopup, long lowBalanceThreshold) {
    public static SettingsView of(Settings s) {
      return new SettingsView(s.minTopup(), s.maxTopup(), s.lowBalanceThreshold());
    }
  }
}
