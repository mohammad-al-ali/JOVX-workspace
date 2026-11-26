package com.jovx.api.notifications.model;

import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

public final class NotificationModels {
  private NotificationModels() {}

  public static final int MAX_TITLE = 120, MAX_BODY = 500, MAX_ATTEMPTS = 6;

  public enum Platform { ANDROID, IOS, WEB }

  public enum OutboxStatus { PENDING, SENT, SKIPPED, FAILED }

  public enum Audience { MEMBER, PARTNER }

  /** What the recipient did with a notification; each type is recorded once per notification. */
  public enum EventType { OPENED, CLICKED, DESTINATION_OPENED }

  /** Caps of the optional event metadata: a flat object of strings, booleans and whole numbers. */
  public static final int MAX_METADATA_KEYS = 10, MAX_METADATA_TEXT = 200, MAX_METADATA_BYTES = 1024;

  public record Notification(
      UUID id, UUID accountId, String kind, String title, String body, Map<String, String> data, Instant createdAt,
      Instant readAt) {}

  /** A due outbox row joined with what the push needs. */
  public record Pending(UUID notificationId, UUID accountId, String kind, String title, String body,
      Map<String, String> data, int attempts) {}

  public enum MessageAudience { PARTNERS, MEMBERS }

  public record SentMessage(UUID id, MessageAudience audience, UUID partnerId, String title, String body,
      int recipients, Instant createdAt) {}

  /** Notifications retained in inboxes; older ones are deleted by the daily cleanup. */
  public static final java.time.Duration RETENTION = java.time.Duration.ofDays(90);

  public record EventSetting(String kind, Audience audience, boolean enabled) {}

  /** Outcome of one push to one device. */
  public enum PushResult { SENT, INVALID_TOKEN, RETRY, FAILED }

  /** Pure delivery and event rules. */
  public static final class Rules {
    private Rules() {}

    private static final Pattern METADATA_KEY = Pattern.compile("[A-Za-z0-9_.-]{1,40}");

    /** Key count, key names and value types; the size of the whole object is checked on its JSON form. */
    public static boolean flatMetadata(Map<String, Object> metadata) {
      return metadata.size() <= MAX_METADATA_KEYS && metadata.entrySet().stream()
          .allMatch(e -> METADATA_KEY.matcher(e.getKey()).matches() && metadataValue(e.getValue()));
    }

    private static boolean metadataValue(Object value) {
      if (value instanceof Boolean || value instanceof Integer || value instanceof Long) return true;
      // The database refuses NUL and unpaired surrogates inside JSON text.
      return value instanceof String text && text.length() <= MAX_METADATA_TEXT
          && text.codePoints().noneMatch(c -> c == 0 || (c >= Character.MIN_SURROGATE && c <= Character.MAX_SURROGATE));
    }

    /** 30 s, 1 min, 2 min, 4 min, 8 min between attempts; FAILED after {@link #MAX_ATTEMPTS}. */
    public static Duration backoff(int attemptsSoFar) {
      return Duration.ofSeconds(30L << Math.min(Math.max(attemptsSoFar - 1, 0), 10));
    }

    /** Titles and bodies are cut to the column sizes; blank text is never stored. */
    public static String clip(String text, int max) {
      String t = text == null ? "" : text.strip();
      return t.length() <= max ? t : t.substring(0, max - 1) + "…";
    }
  }
}
