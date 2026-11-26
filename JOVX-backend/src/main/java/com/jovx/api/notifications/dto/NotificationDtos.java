package com.jovx.api.notifications.dto;

import com.jovx.api.notifications.model.NotificationModels.*;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.*;

public final class NotificationDtos {
  private NotificationDtos() {}

  public record DeviceRequest(@NotBlank @Size(max = 512) String token, @NotNull Platform platform) {
    @Override
    public String toString() {
      return "DeviceRequest[redacted]";
    }
  }

  public record DeviceRemoval(@NotBlank @Size(max = 512) String token) {
    @Override
    public String toString() {
      return "DeviceRemoval[redacted]";
    }
  }

  public record NotificationView(
      UUID id, String kind, String title, String body, Map<String, String> data, Instant createdAt, boolean read) {
    public static NotificationView of(Notification n) {
      return new NotificationView(n.id(), n.kind(), n.title(), n.body(), n.data(), n.createdAt(), n.readAt() != null);
    }
  }

  public record InboxView(long unread, List<NotificationView> items) {}

  public record SettingView(String kind, Audience audience, boolean enabled) {
    public static SettingView of(EventSetting s) {
      return new SettingView(s.kind(), s.audience(), s.enabled());
    }
  }

  public record SettingChange(@NotBlank @Size(max = 40) String kind, @NotNull Boolean enabled) {}

  public record SettingsRequest(@NotEmpty @Size(max = 50) List<@Valid SettingChange> changes) {}

  /** partnerId null: every active partner. */
  public record MessageRequest(
      @NotNull UUID requestId, UUID partnerId, @NotBlank @Size(max = 120) String title,
      @NotBlank @Size(max = 500) String body) {}

  public record MessageResult(int recipients) {}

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
