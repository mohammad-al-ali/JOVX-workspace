package com.jovx.api.notifications.dto;

import com.jovx.api.notifications.model.NotificationModels.*;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.time.format.DateTimeFormatter;
import java.util.*;

public final class NotificationDtos {
  private NotificationDtos() {}

  /** No control characters; the database refuses NUL in text. */
  private static final String PRINTABLE = "^[^\\p{Cc}]*$";
  private static final String HOUR_MINUTE = "^([01][0-9]|2[0-3]):[0-5][0-9]$";

  /** appVersion and locale are optional and only stored. */
  public record DeviceRequest(
      @NotBlank @Size(max = 512) String token,
      @NotNull Platform platform,
      @Size(max = 64) @Pattern(regexp = PRINTABLE) @Schema(types = {"string", "null"}, maxLength = 64)
          String appVersion,
      @Size(max = 32) @Pattern(regexp = PRINTABLE) @Schema(types = {"string", "null"}, maxLength = 32)
          String locale) {
    @Override
    public String toString() {
      return "DeviceRequest[redacted]";
    }
  }

  public record LanguageRequest(@NotNull @Pattern(regexp = "ar|en|ku") String language) {}

  public record DeviceRemoval(@NotBlank @Size(max = 512) String token) {
    @Override
    public String toString() {
      return "DeviceRemoval[redacted]";
    }
  }

  /** category, actionType, actionValue and priority are derived from the kind by the server. */
  @Schema(requiredProperties = {"id", "kind", "title", "body", "data", "createdAt", "read", "category",
      "actionType", "actionValue", "priority"})
  public record NotificationView(
      UUID id, String kind, String title, String body, Map<String, String> data, Instant createdAt, boolean read,
      Category category,
      @Schema(description = "Where a tap leads: membership, support, savings, partner_wallet,"
          + " partner_notifications or none") String actionType,
      @Schema(description = "The ticket id when actionType is support, otherwise empty") String actionValue,
      Priority priority) {
    public static NotificationView of(Notification n) {
      var shown = Presentation.of(n.kind(), n.data());
      return new NotificationView(n.id(), n.kind(), n.title(), n.body(), n.data(), n.createdAt(), n.readAt() != null,
          shown.category(), shown.actionType(), shown.actionValue(), shown.priority());
    }
  }

  public record InboxView(long unread, List<NotificationView> items) {}

  /** total: every unread notification; support: unread support replies; jovx: unread administration messages. */
  @Schema(requiredProperties = {"total", "support", "store", "rewards", "jovx"})
  public record UnreadSummaryView(long total, long support, long store, long rewards, long jovx) {
    /** Nothing raises store or reward notifications yet, so both are zero. */
    public static UnreadSummaryView of(Unread u) {
      return new UnreadSummaryView(u.total(), u.support(), 0, 0, u.jovx());
    }
  }

  @Schema(requiredProperties = {"weekStart", "weekEnd", "items", "hasMore", "unread"})
  public record WeeklyInboxView(
      Instant weekStart,
      Instant weekEnd,
      List<NotificationView> items,
      boolean hasMore,
      @Schema(types = {"string", "null"},
          description = "UTC time with up to microseconds; send it back unchanged as beforeCreatedAt")
          String nextBeforeCreatedAt,
      @Schema(types = {"string", "null"}, format = "uuid") UUID nextBeforeId,
      UnreadSummaryView unread) {}

  /** Damascus wall-clock times; start is inside the window, end is not, and the window may pass midnight. */
  @Schema(requiredProperties = {"enabled", "start", "end"})
  public record QuietHoursBody(
      @NotNull Boolean enabled,
      @NotNull @Pattern(regexp = HOUR_MINUTE) String start,
      @NotNull @Pattern(regexp = HOUR_MINUTE) String end) {
    private static final DateTimeFormatter FORMAT = DateTimeFormatter.ofPattern("HH:mm", Locale.ROOT);

    public static QuietHoursBody of(QuietHours q) {
      return new QuietHoursBody(q.enabled(), FORMAT.format(q.start()), FORMAT.format(q.end()));
    }
  }

  /** The whole of a member's push settings, both as read and as saved. */
  @Schema(requiredProperties = {"offers", "partners", "prizes", "store", "savings", "orders", "support",
      "quietHours"})
  public record PushSettingsBody(
      @NotNull Boolean offers,
      @NotNull Boolean partners,
      @NotNull Boolean prizes,
      @NotNull Boolean store,
      @NotNull Boolean savings,
      @NotNull Boolean orders,
      @NotNull Boolean support,
      @NotNull @Valid QuietHoursBody quietHours) {
    public static PushSettingsBody of(PushSettings s) {
      return new PushSettingsBody(s.offers(), s.partners(), s.prizes(), s.store(), s.savings(), s.orders(),
          s.support(), QuietHoursBody.of(s.quietHours()));
    }
  }

  public record SettingView(String kind, Audience audience, boolean enabled) {
    public static SettingView of(EventSetting s) {
      return new SettingView(s.kind(), s.audience(), s.enabled());
    }
  }

  public record SettingChange(@NotBlank @Size(max = 40) String kind, @NotNull Boolean enabled) {}

  public record NotificationSettingsRequest(@NotEmpty @Size(max = 50) List<@Valid SettingChange> changes) {}

  /** partnerId null: every active partner. */
  public record MessageRequest(
      @NotNull UUID requestId, UUID partnerId, @NotBlank @Size(max = 120) String title,
      @NotBlank @Size(max = 500) String body) {}

  public record MessageResult(int recipients) {}

  /** Accounts a message to this audience would be raised for now; those who switched it off are not known here. */
  public record AudienceSize(MessageAudience audience, int accounts) {}

  /** audience MEMBERS goes to every member with a current membership; partnerId only with PARTNERS. */
  public record AudienceMessageRequest(
      @NotNull UUID requestId, @NotNull MessageAudience audience, UUID partnerId,
      @NotBlank @Size(max = 120) String title, @NotBlank @Size(max = 500) String body) {}

  public record SentMessageView(UUID id, MessageAudience audience, UUID partnerId, String title, String body,
      int recipients, Instant createdAt) {
    public static SentMessageView of(SentMessage m) {
      return new SentMessageView(m.id(), m.audience(), m.partnerId(), m.title(), m.body(), m.recipients(), m.createdAt());
    }
  }

  public record EventRequest(
      @NotNull EventType eventType,
      @Schema(types = {"object", "null"},
          description = "Optional flat object: at most 10 keys matching [A-Za-z0-9_.-]{1,40}; values are strings"
              + " (at most 200 characters, no NUL), booleans or 64-bit whole numbers, never null, arrays or objects;"
              + " at most 1024 bytes as compact UTF-8 JSON. Stored with the first report of a type, never returned.")
      Map<String, Object> metadata) {
    @Override
    public String toString() {
      return "EventRequest[eventType=" + eventType + ", metadata redacted]";
    }
  }

  /** How many notifications have each event; one notification counts once per type. */
  @Schema(requiredProperties = {"opened", "clicked", "destinationOpened"})
  public record EventCounts(long opened, long clicked, long destinationOpened) {}

  /** Delivery and events of the notifications created in the last 7 days. */
  @Schema(requiredProperties = {"events"})
  public record DeliveryStats(long sent, long pending, long skipped, long failed, EventCounts events) {}

  public record PreferenceView(String kind, boolean muted) {}

  public record PreferenceChange(@NotBlank @Size(max = 40) String kind, @NotNull Boolean muted) {}
}
