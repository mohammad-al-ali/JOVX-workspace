package com.jovx.api.ratings.model;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/**
 * Partner ratings (owner decisions 2026-12-04). Two defaults the owner has not confirmed yet are switches here:
 * {@link #ONLY_ACTIVE_PARTNERS} and {@link #NOTIFY_WHILE_HIDDEN}. A third, that a hidden rating leaves the average,
 * the count, the distribution and every list but administration's, is the {@code status='VISIBLE'} filter of
 * {@code RatingRepository}.
 */
public final class RatingModels {
  private RatingModels() {}

  public static final int MIN_STARS = 1, MAX_STARS = 5;
  /** A rating of this many stars or fewer needs a reason; above it the reason is optional. */
  public static final int REASON_REQUIRED_UP_TO = 3;
  public static final int MAX_LABEL = 60, MAX_HIDE_REASON = 200, MAX_SORT_ORDER = 10_000;
  /** Lists are paged like the public stores list. */
  public static final int DEFAULT_LIMIT = 20, MAX_LIMIT = 50, MAX_OFFSET = 10_000;

  /** Default (unconfirmed): only an ACTIVE partner can be rated (PARTNER_NOT_ACTIVE otherwise). */
  public static final boolean ONLY_ACTIVE_PARTNERS = true;
  /** Default (unconfirmed): the partner is not told about changes to a rating it cannot see. */
  public static final boolean NOTIFY_WHILE_HIDDEN = false;

  public enum Status { VISIBLE, HIDDEN }

  public static boolean validStars(Integer stars) {
    return stars != null && stars >= MIN_STARS && stars <= MAX_STARS;
  }

  public static boolean reasonRequired(int stars) {
    return stars <= REASON_REQUIRED_UP_TO;
  }

  /**
   * One account's rating of one partner. {@code updatedAt} is the member's latest change; hiding and restoring do
   * not touch it. The hidden fields are all set while HIDDEN and all null while VISIBLE.
   */
  public record Rating(
      UUID id, UUID partnerId, UUID account, int stars, UUID reasonId, Status status, String hiddenReason,
      UUID hiddenBy, Instant hiddenAt, Instant createdAt, Instant updatedAt) {

    public static Rating given(UUID partnerId, UUID account, int stars, UUID reasonId, Instant now) {
      return new Rating(UUID.randomUUID(), partnerId, account, stars, reasonId, Status.VISIBLE, null, null, null, now,
          now);
    }

    public boolean visible() {
      return status == Status.VISIBLE;
    }

    /** The member's edit; a hidden rating stays hidden. */
    public Rating edited(int newStars, UUID newReason, Instant now) {
      return new Rating(id, partnerId, account, newStars, newReason, status, hiddenReason, hiddenBy, hiddenAt,
          createdAt, now);
    }

    public Rating hide(String reason, UUID actor, Instant now) {
      if (!visible()) throw new IllegalStateException("Already hidden");
      return new Rating(id, partnerId, account, stars, reasonId, Status.HIDDEN, reason, actor, now, createdAt,
          updatedAt);
    }

    public Rating restore() {
      if (visible()) throw new IllegalStateException("Not hidden");
      return new Rating(id, partnerId, account, stars, reasonId, Status.VISIBLE, null, null, null, createdAt,
          updatedAt);
    }
  }

  /** What a member's PUT changes compared with the stored rating (none: a first rating). */
  public enum Change {
    NEW, STARS, REASON_ONLY, NOTHING;

    public static Change of(Optional<Rating> before, int stars, UUID reasonId) {
      if (before.isEmpty()) return NEW;
      var b = before.get();
      if (b.stars() != stars) return STARS;
      return java.util.Objects.equals(b.reasonId(), reasonId) ? NOTHING : REASON_ONLY;
    }

    /** Owner decision: the partner hears about a new rating and changed stars, not about a changed reason. */
    public boolean notifiesPartner(boolean visible) {
      return (this == NEW || this == STARS) && (visible || NOTIFY_WHILE_HIDDEN);
    }
  }

  /** {@code label} is shown with every rating that uses it, even after the reason is switched off. */
  public record Reason(UUID id, String label, boolean active, int sortOrder, Instant createdAt, Instant updatedAt) {}

  /** A rating with the label of its reason (null without a reason). */
  public record Listed(Rating rating, String reasonLabel) {}

  /** Visible ratings of one partner: how many gave each number of stars. */
  public record Summary(Map<Integer, Integer> perStar) {
    public Summary {
      perStar = Map.copyOf(perStar);
    }

    public int count() {
      return perStar.values().stream().mapToInt(Integer::intValue).sum();
    }

    public int of(int stars) {
      return perStar.getOrDefault(stars, 0);
    }

    /** Null when nobody rated. */
    public BigDecimal average() {
      int count = count();
      if (count == 0) return null;
      long sum = perStar.entrySet().stream().mapToLong(e -> (long) e.getKey() * e.getValue()).sum();
      return average(sum, count);
    }

    /** Stars to one decimal place, half up: 4.25 shows as 4.3. */
    public static BigDecimal average(long sum, int count) {
      return BigDecimal.valueOf(sum).divide(BigDecimal.valueOf(count), 1, RoundingMode.HALF_UP);
    }
  }

  /** Visible ratings of one partner: how many and their stars added up. */
  public record Totals(int count, long sum) {
    public BigDecimal average() {
      return Summary.average(sum, count);
    }
  }

  /** What administration may store as a reason label or a hiding reason. */
  public static final class Texts {
    private Texts() {}

    public static Optional<String> label(String value) {
      return oneLine(value, MAX_LABEL);
    }

    public static Optional<String> hideReason(String value) {
      return oneLine(value, MAX_HIDE_REASON);
    }

    /**
     * Surrounding blank space removed; one line with no control characters, no broken surrogate pairs and none of
     * the characters that embed, override or isolate text direction. Empty when it may not be stored.
     */
    private static Optional<String> oneLine(String value, int max) {
      if (value == null) return Optional.empty();
      String text = value.strip();
      boolean plain = text.codePoints().allMatch(c -> !Character.isISOControl(c)
          && Character.getType(c) != Character.SURROGATE
          && !(c >= 0x2028 && c <= 0x202E) && !(c >= 0x2066 && c <= 0x2069));
      return !text.isEmpty() && text.length() <= max && plain ? Optional.of(text) : Optional.empty();
    }
  }
}
