package com.jovx.api.ads.model;

import com.jovx.api.ads.model.AdModels.*;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.*;

/**
 * Pure ad rules (owner decisions 2026-12-04): when a campaign is in force, what administration may set, and the order
 * a place shows its campaigns in. No clock of its own and no storage: callers pass the time and the rows.
 */
public final class AdRules {
  private AdRules() {}

  /** The longest window a campaign may have: a year, counting a leap day. */
  public static final Duration MAX_WINDOW = Duration.ofDays(366);
  /** How far ahead a campaign may start, counted from now. */
  public static final Duration MAX_LEAD = Duration.ofDays(366);
  public static final int MIN_PRIORITY = 1;
  public static final int MAX_PRIORITY = 100;
  /** The most ads one place answers (the Home carousel; the other places show one at a time). */
  public static final int MAX_ITEMS = 5;
  public static final int MAX_TITLE = 80;
  public static final int MAX_SUBTITLE = 160;
  /** The longest range of days one counts request may cover. */
  public static final int MAX_STATS_DAYS = 366;

  /** Not paused or archived, has its image, and now is in [startsAt, endsAt). */
  public static boolean inForce(Campaign c, Instant now) {
    return c.status() == CampaignStatus.ACTIVE
        && c.imageKey() != null
        && !now.isBefore(c.startsAt())
        && now.isBefore(c.endsAt());
  }

  /**
   * Checks a window asked for by administration at {@code now}. The end must be after the start and still ahead, the
   * window at most {@link #MAX_WINDOW} long, and the start at most {@link #MAX_LEAD} ahead. A start in the past is
   * allowed (the campaign is in force at once).
   *
   * @return the error code, or null when acceptable
   */
  public static String windowError(Instant startsAt, Instant endsAt, Instant now) {
    if (startsAt == null || endsAt == null || !endsAt.isAfter(startsAt)) return "INVALID_AD_WINDOW";
    if (Duration.between(startsAt, endsAt).compareTo(MAX_WINDOW) > 0) return "AD_WINDOW_TOO_LONG";
    if (startsAt.isAfter(now.plus(MAX_LEAD))) return "INVALID_AD_WINDOW";
    if (!endsAt.isAfter(now)) return "AD_WINDOW_ENDED";
    return null;
  }

  /** The text as stored: surrounding blank space removed. Null stays null. */
  public static String normalized(String text) {
    return text == null ? null : text.strip();
  }

  /** One line of 1..max characters without control characters (no line breaks, tabs or NUL). */
  public static boolean validLine(String text, int max) {
    if (text == null || text.isEmpty() || text.length() > max) return false;
    return text.codePoints().noneMatch(Character::isISOControl);
  }

  public static boolean validPriority(int priority) {
    return priority >= MIN_PRIORITY && priority <= MAX_PRIORITY;
  }

  /**
   * The order of one place: higher priority first. Campaigns of equal priority take turns: their base order is
   * (start, id) and it moves one place per Damascus day, so everyone sees the same order for a day and each campaign
   * reaches the front in turn (as the featured partners do). At most {@code limit} are returned.
   */
  public static List<Campaign> order(List<Campaign> campaigns, long day, int limit) {
    var byPriority = new TreeMap<Integer, List<Campaign>>(Comparator.reverseOrder());
    for (var c : campaigns) byPriority.computeIfAbsent(c.priority(), k -> new ArrayList<>()).add(c);
    var ordered = new ArrayList<Campaign>();
    for (var group : byPriority.values()) {
      group.sort(Comparator.comparing(Campaign::startsAt).thenComparing(Campaign::id));
      int n = group.size();
      int shift = (int) Math.floorMod(day, (long) n);
      for (int i = 0; i < n; i++) ordered.add(group.get((i + shift) % n));
    }
    return ordered.size() > limit ? List.copyOf(ordered.subList(0, limit)) : List.copyOf(ordered);
  }

  /** from and to are both set, from not after to, and the range holds at most {@link #MAX_STATS_DAYS} days. */
  public static boolean validRange(LocalDate from, LocalDate to) {
    return from != null && to != null && !from.isAfter(to) && ChronoUnit.DAYS.between(from, to) < MAX_STATS_DAYS;
  }
}
