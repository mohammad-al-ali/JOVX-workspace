package com.jovx.api.rewards.model;

import com.jovx.api.rewards.model.RewardModels.*;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;

/**
 * Pure points store rules (owner decisions 2026-12-18): what administration may set, what members see, when a
 * reservation ends and when it is reminded. No clock of its own and no storage: callers pass the time and the rows.
 */
public final class RewardRules {
  private RewardRules() {}

  /** Every deadline, reminder and "last day" follows Damascus calendar days. */
  public static final ZoneId DAMASCUS = ZoneId.of("Asia/Damascus");
  /** Months a reservation stays collectable when administration does not say (owner decision). */
  public static final int DEFAULT_MONTHS = 3;
  /** Technical bounds, not owner decisions: they keep dates and numbers in range. */
  public static final int MAX_MONTHS = 60;
  public static final long MAX_POINTS = 1_000_000_000L;
  public static final int MAX_STOCK = 1_000_000;
  public static final int MAX_NAME = 120, MAX_DESCRIPTION = 1000, MAX_PLACE = 300, MAX_REASON = 300;
  /** One reminder, this many days before the last day (owner decision). */
  public static final int REMINDER_DAYS = 3;
  /** How long a hand-over scan lets its scanner deliver; the same five minutes as a point-of-sale scan. */
  public static final Duration SCAN_WINDOW = Duration.ofMinutes(5);

  // ---- what administration sets ----

  /** The text as stored: surrounding blank space removed. Null stays null. */
  public static String normalized(String text) {
    return text == null ? null : text.strip();
  }

  /** One line of 1..max characters without control characters (no line breaks, tabs or NUL). */
  public static boolean validLine(String text, int max) {
    if (text == null || text.isEmpty() || text.length() > max) return false;
    return text.codePoints().noneMatch(Character::isISOControl);
  }

  /** 1..max characters; line breaks allowed, other control characters not. */
  public static boolean validText(String text, int max) {
    if (text == null || text.isEmpty() || text.length() > max) return false;
    return text.codePoints().noneMatch(c -> Character.isISOControl(c) && c != '\n');
  }

  public static boolean validPrice(long points) {
    return points >= 1 && points <= MAX_POINTS;
  }

  public static boolean validStock(int stock) {
    return stock >= 0 && stock <= MAX_STOCK;
  }

  public static boolean validMonths(int months) {
    return months >= 1 && months <= MAX_MONTHS;
  }

  // ---- what members see ----

  /** The public list and page show a product only while it is published and has a piece left. */
  public static boolean shown(Product p) {
    return p.visibility() == Visibility.PUBLISHED && p.stock() > 0;
  }

  // ---- the deadline ----

  /** The Damascus day of the reservation plus the product's months: the last day the piece can be collected. */
  public static LocalDate lastDay(Instant reservedAt, int months) {
    return LocalDate.ofInstant(reservedAt, DAMASCUS).plusMonths(months);
  }

  /** The end of the last day in Damascus, as the instant that day ends (exclusive): the next day's first moment. */
  public static Instant expiresAt(LocalDate lastDay) {
    return lastDay.plusDays(1).atStartOfDay(DAMASCUS).toInstant();
  }

  /**
   * True when the one reminder is due: still READY and not past its deadline, not reminded yet, and today (Damascus)
   * is the last day minus {@link #REMINDER_DAYS} or later (a missed day still gets its reminder).
   */
  public static boolean reminderDue(Reservation r, Instant now) {
    if (r.status() != Status.READY || r.reminderSentAt() != null || r.pastDeadline(now)) return false;
    LocalDate today = LocalDate.ofInstant(now, DAMASCUS);
    return !today.isBefore(r.lastDay().minusDays(REMINDER_DAYS));
  }
}
