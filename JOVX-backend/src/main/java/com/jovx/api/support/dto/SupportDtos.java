package com.jovx.api.support.dto;

import com.jovx.api.support.model.SupportModels;
import com.jovx.api.support.model.SupportModels.*;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class SupportDtos {
  private SupportDtos() {}

  /** As sent: CRLF line endings may double the length before they are stored as line feeds. */
  public static final int MAX_BODY_AS_SENT = 2 * SupportModels.MAX_BODY;

  /** The subject's length is checked after trimming, so it has no limit as sent. */
  public record CreateTicketRequest(
      @NotNull UUID requestId,
      @NotBlank String subject,
      @NotBlank @Size(max = MAX_BODY_AS_SENT) String body) {
    @Override
    public String toString() {
      return "CreateTicketRequest[requestId=" + requestId + ", redacted]";
    }
  }

  public record ReplyRequest(@NotNull UUID requestId, @NotBlank @Size(max = MAX_BODY_AS_SENT) String body) {
    @Override
    public String toString() {
      return "ReplyRequest[requestId=" + requestId + ", redacted]";
    }
  }

  /** A read mark is null until the receiving side marks the ticket read, and always null on the sender's side. */
  @Schema(requiredProperties = {"id", "senderType", "body", "createdAt"})
  public record SupportMessageView(
      UUID id,
      SenderType senderType,
      String body,
      Instant createdAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant readByMemberAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant readByAdminAt) {

    public static SupportMessageView of(Message m) {
      return new SupportMessageView(m.id(), m.senderType(), m.body(), m.createdAt(), m.readByMemberAt(),
          m.readByAdminAt());
    }

    @Override
    public String toString() {
      return "SupportMessageView[id=" + id + ", redacted]";
    }
  }

  // ---- member ----

  /** {@code unreadCount}: support messages the member has not marked read. */
  @Schema(requiredProperties = {"id", "subject", "status", "createdAt", "lastMessageAt", "unreadCount"})
  public record SupportTicketSummaryView(
      UUID id, String subject, Status status, Instant createdAt, Instant lastMessageAt, int unreadCount) {

    public static SupportTicketSummaryView of(ListedTicket row) {
      var t = row.ticket();
      return new SupportTicketSummaryView(t.id(), t.subject(), t.status(), t.createdAt(), t.lastMessageAt(),
          row.unread());
    }

    @Override
    public String toString() {
      return "SupportTicketSummaryView[id=" + id + ", status=" + status + ", redacted]";
    }
  }

  @Schema(requiredProperties = {"id", "subject", "status", "createdAt", "updatedAt", "lastMessageAt"})
  public record SupportTicketView(
      UUID id,
      String subject,
      Status status,
      Instant createdAt,
      Instant updatedAt,
      Instant lastMessageAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant closedAt) {

    public static SupportTicketView of(Ticket t) {
      return new SupportTicketView(t.id(), t.subject(), t.status(), t.createdAt(), t.updatedAt(), t.lastMessageAt(),
          t.closedAt());
    }

    @Override
    public String toString() {
      return "SupportTicketView[id=" + id + ", status=" + status + ", redacted]";
    }
  }

  /** {@code messages} are oldest first; {@code hasMore} means older ones exist before the first of them. */
  @Schema(requiredProperties = {"ticket", "messages", "hasMore"})
  public record SupportTicketDetailView(SupportTicketView ticket, List<SupportMessageView> messages, boolean hasMore) {}

  /** The ticket as it is now and the message the request wrote. */
  @Schema(requiredProperties = {"ticket", "message"})
  public record SupportPostView(SupportTicketView ticket, SupportMessageView message) {}

  // ---- administration ----

  /** PARTNER: the member fields hold the owner's account, the partner's name and the owner's phone; no number. */
  public enum CustomerType { MEMBER, PARTNER }

  /** {@code unreadCount}: member messages no administrator has marked read. */
  @Schema(requiredProperties = {"id", "subject", "status", "createdAt", "lastMessageAt", "unreadCount",
      "memberId", "customerType"})
  public record AdminSupportTicketSummaryView(
      UUID id,
      String subject,
      Status status,
      Instant createdAt,
      Instant lastMessageAt,
      int unreadCount,
      UUID memberId,
      @Schema(types = {"string", "null"}) String memberNumber,
      @Schema(types = {"string", "null"}) String memberName,
      @Schema(types = {"string", "null"}) String memberPhone,
      CustomerType customerType) {
    @Override
    public String toString() {
      return "AdminSupportTicketSummaryView[id=" + id + ", status=" + status + ", redacted]";
    }
  }

  @Schema(requiredProperties = {"id", "subject", "status", "createdAt", "updatedAt", "lastMessageAt",
      "memberId", "customerType"})
  public record AdminSupportTicketView(
      UUID id,
      String subject,
      Status status,
      Instant createdAt,
      Instant updatedAt,
      Instant lastMessageAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant closedAt,
      UUID memberId,
      @Schema(types = {"string", "null"}) String memberNumber,
      @Schema(types = {"string", "null"}) String memberName,
      @Schema(types = {"string", "null"}) String memberPhone,
      CustomerType customerType) {
    @Override
    public String toString() {
      return "AdminSupportTicketView[id=" + id + ", status=" + status + ", redacted]";
    }
  }

  @Schema(requiredProperties = {"ticket", "messages", "hasMore"})
  public record AdminSupportTicketDetailView(
      AdminSupportTicketView ticket, List<SupportMessageView> messages, boolean hasMore) {}

  @Schema(requiredProperties = {"ticket", "message"})
  public record AdminSupportPostView(AdminSupportTicketView ticket, SupportMessageView message) {}
}
