package com.jovx.api.notifications.model;

import com.jovx.api.notifications.api.Notifier;
import java.time.DayOfWeek;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeParseException;
import java.time.temporal.TemporalAdjusters;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.regex.Pattern;

public final class NotificationModels {
  private NotificationModels() {}

  public static final int MAX_TITLE = 120, MAX_BODY = 500, MAX_ATTEMPTS = 6;

  public enum Platform { ANDROID, IOS, WEB }

  public enum OutboxStatus { PENDING, SENT, SKIPPED, FAILED }

  public enum Audience { MEMBER, PARTNER, ADMIN }

  /** How the app groups a notification. Derived from its kind, never stored. */
  public enum Category { MEMBERSHIP, SUPPORT, SAVINGS, ACCOUNT, STORE, GENERAL }

  public enum Priority { NORMAL, HIGH }

  /** Quiet hours and inbox weeks follow this clock. */
  public static final ZoneId DAMASCUS = ZoneId.of("Asia/Damascus");

  /** What the recipient did with a notification; each type is recorded once per notification. */
  public enum EventType { OPENED, CLICKED, DESTINATION_OPENED }

  /** Caps of the optional event metadata: a flat object of strings, booleans and whole numbers. */
  public static final int MAX_METADATA_KEYS = 10, MAX_METADATA_TEXT = 200, MAX_METADATA_BYTES = 1024;

  public record Notification(
      UUID id, UUID accountId, String kind, String title, String body, Map<String, String> data, Instant createdAt,
      Instant readAt) {}

  /** What the app needs to group a notification and to open its destination. */
  public record Presentation(Category category, String actionType, String actionValue, Priority priority) {
    private static final String NONE = "none";

    /** An unknown kind is general, opens nothing and is of normal priority. */
    public static Presentation of(String kind, Map<String, String> data) {
      return switch (kind) {
        case Notifier.MEMBERSHIP_RENEWED, Notifier.MEMBERSHIP_EXPIRING, Notifier.FAMILY_ACCOUNT_REMOVED ->
            normal(Category.MEMBERSHIP, "membership");
        case Notifier.SUPPORT_REPLY -> new Presentation(Category.SUPPORT, "support",
            data.getOrDefault("ticketId", ""), Priority.NORMAL);
        // Points store: the member app opens the reservation by its id (the screen is not built yet).
        case Notifier.REWARD_RESERVED, Notifier.REWARD_REMINDER, Notifier.REWARD_EXPIRED, Notifier.REWARD_DELIVERED,
            Notifier.REWARD_CANCELLED -> new Presentation(Category.STORE, "rewards",
            data.getOrDefault("reservationId", ""), Priority.NORMAL);
        case Notifier.SALE_RECEIPT -> normal(Category.SAVINGS, "savings");
        // The app has no cancellation screen; data.cancellationId stays available to it.
        case Notifier.SALE_CANCEL_REQUESTED -> new Presentation(Category.ACCOUNT, "savings", "", Priority.HIGH);
        // A security notice: it opens nothing.
        case Notifier.OFFLINE_DEVICE_ENROLLED -> new Presentation(Category.ACCOUNT, NONE, "", Priority.HIGH);
        // Partner kinds: only destinations the partner app already knows.
        case Notifier.LOW_BALANCE, Notifier.WALLET_REQUEST_RESULT -> normal(Category.ACCOUNT, "partner_wallet");
        case Notifier.SALE_CANCEL_RESULT -> normal(Category.ACCOUNT, NONE);
        case Notifier.PRODUCT_REVIEWED, Notifier.PARTNER_RATED, Notifier.STORE_LOGO_REVIEWED -> normal(Category.STORE, NONE);
        case Notifier.ADMIN_MESSAGE -> normal(Category.GENERAL, "partner_notifications");
        // Administration kinds: the destinations the Admin app knows.
        case Notifier.ADMIN_SUPPORT_MESSAGE -> new Presentation(Category.SUPPORT, "support_waiting",
            data.getOrDefault("ticketId", ""), Priority.NORMAL);
        case Notifier.ADMIN_PARTNER_PENDING -> new Presentation(Category.STORE, "partners",
            data.getOrDefault("partnerId", ""), Priority.NORMAL);
        case Notifier.ADMIN_DELETION_REQUESTED -> new Presentation(Category.ACCOUNT, "account_deletions",
            data.getOrDefault("requestId", ""), Priority.NORMAL);
        case Notifier.ADMIN_RENEWAL_REQUESTED -> new Presentation(Category.MEMBERSHIP, "membership_renewals",
            data.getOrDefault("requestId", ""), Priority.NORMAL);
        case Notifier.ADMIN_TOPUP_REQUESTED -> new Presentation(Category.ACCOUNT, "wallet_topups",
            data.getOrDefault("requestId", ""), Priority.NORMAL);
        case Notifier.ADMIN_REFUND_REQUESTED -> new Presentation(Category.ACCOUNT, "wallet_refunds",
            data.getOrDefault("requestId", ""), Priority.NORMAL);
        default -> normal(Category.GENERAL, NONE);
      };
    }

    private static Presentation normal(Category category, String actionType) {
      return new Presentation(category, actionType, "", Priority.NORMAL);
    }
  }

  /**
   * A daily window in Damascus time during which pushes wait: the start is inside, the end is not, and a
   * window whose start is later than its end passes midnight.
   */
  public record QuietHours(boolean enabled, LocalTime start, LocalTime end) {
    public static final QuietHours DEFAULT = new QuietHours(false, LocalTime.of(22, 0), LocalTime.of(8, 0));
    /** Leaves at least eight hours of every day in which a waiting push goes out. */
    public static final Duration MAX_LENGTH = Duration.ofHours(16);

    /** Whether the window is neither empty nor longer than {@link #MAX_LENGTH} on the clock face. */
    public boolean acceptableLength() {
      Duration length = Duration.between(start, end);
      if (length.isNegative()) length = length.plusDays(1);
      return !length.isZero() && length.compareTo(MAX_LENGTH) <= 0;
    }

    /** When the window holding {@code now} ends; empty outside the window or while switched off. */
    public Optional<Instant> endOfWindow(Instant now) {
      if (!enabled) return Optional.empty();
      var local = now.atZone(DAMASCUS);
      LocalTime time = local.toLocalTime();
      boolean overnight = start.isAfter(end);
      boolean afterStart = !time.isBefore(start), beforeEnd = time.isBefore(end);
      boolean inside = overnight ? afterStart || beforeEnd : afterStart && beforeEnd;
      if (!inside) return Optional.empty();
      LocalDate day = overnight && afterStart ? local.toLocalDate().plusDays(1) : local.toLocalDate();
      var at = day.atTime(end).atZone(DAMASCUS);
      // A repeated wall-clock hour: never answer an instant that has already passed.
      if (!at.toInstant().isAfter(now)) at = at.withLaterOffsetAtOverlap();
      return Optional.of(at.toInstant());
    }
  }

  /** A member's push switches and quiet hours; without a stored row the {@link #DEFAULT} applies. */
  public record PushSettings(boolean offers, boolean partners, boolean prizes, boolean store, boolean savings,
      boolean orders, boolean support, QuietHours quietHours) {
    public static final PushSettings DEFAULT =
        new PushSettings(true, true, true, true, true, true, true, QuietHours.DEFAULT);

    /** Membership, account and general pushes have no switch. */
    public boolean allows(Category category) {
      return switch (category) {
        case SAVINGS -> savings;
        case SUPPORT -> support;
        case STORE -> store;
        case MEMBERSHIP, ACCOUNT, GENERAL -> true;
      };
    }
  }

  /** Saturday 00:00 up to, not including, the next Saturday 00:00 in Damascus. */
  public record Week(Instant start, Instant end) {
    /** About a hundred years back. */
    public static final int MAX_OFFSET = 5200;

    /** The week holding {@code now}, moved {@code offset} weeks into the past. */
    public static Week of(int offset, Instant now) {
      LocalDate saturday = now.atZone(DAMASCUS).toLocalDate()
          .with(TemporalAdjusters.previousOrSame(DayOfWeek.SATURDAY)).minusWeeks(offset);
      return new Week(saturday.atStartOfDay(DAMASCUS).toInstant(),
          saturday.plusWeeks(1).atStartOfDay(DAMASCUS).toInstant());
    }

    public boolean contains(Instant instant) {
      return !instant.isBefore(start) && instant.isBefore(end);
    }
  }

  /** The last item of a page: the next page holds what is older, or equally old with a smaller id. */
  public record Cursor(Instant createdAt, UUID id) {
    /** Empty unless both are present and well formed; the time is no finer than the stored microseconds. */
    public static Optional<Cursor> parse(String createdAt, String id) {
      if (createdAt == null || id == null) return Optional.empty();
      try {
        Instant at = Instant.parse(createdAt);
        UUID uuid = UUID.fromString(id);
        if (at.getNano() % 1000 != 0 || !uuid.toString().equalsIgnoreCase(id)) return Optional.empty();
        return Optional.of(new Cursor(at, uuid));
      } catch (DateTimeParseException | IllegalArgumentException e) {
        return Optional.empty();
      }
    }
  }

  /** Unread notifications of one recipient, whatever their week. */
  public record Unread(long total, long support, long jovx) {}

  /** A due outbox row joined with what the push needs. */
  public record Pending(UUID notificationId, UUID accountId, String kind, String title, String body,
      Map<String, String> data, int attempts, String lastError, boolean read) {}

  public enum MessageAudience { PARTNERS, MEMBERS }

  public record SentMessage(UUID id, MessageAudience audience, UUID partnerId, String title, String body,
      int recipients, Instant createdAt) {}

  /** Notifications retained in inboxes; older ones are deleted by the daily cleanup. */
  public static final java.time.Duration RETENTION = java.time.Duration.ofDays(90);

  public record EventSetting(String kind, Audience audience, boolean enabled) {}

  /** Outcome of one push to one device. WRONG_PROJECT: the token was issued by another Firebase project. */
  public enum PushResult { SENT, INVALID_TOKEN, WRONG_PROJECT, RETRY, FAILED }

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
