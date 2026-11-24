package com.jovx.api.keepalive.service;

import java.time.DateTimeException;
import java.time.Instant;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.Optional;

/**
 * The daily hours during which the server keeps itself awake, in a fixed time zone.
 *
 * <p>{@code from} is inclusive and {@code until} is exclusive. When {@code until} is earlier than
 * {@code from} the window runs past midnight (07:00 to 01:00 covers 07:00-23:59 and 00:00-00:59).
 * When both are equal the window is the whole day.
 */
public record KeepAliveWindow(ZoneId zone, LocalTime from, LocalTime until) {

  /** Empty when any of the three values cannot be parsed ("Asia/Damascus", "07:00", "01:00"). */
  public static Optional<KeepAliveWindow> parse(String zone, String from, String until) {
    try {
      return Optional.of(
          new KeepAliveWindow(ZoneId.of(zone.strip()), LocalTime.parse(from.strip()), LocalTime.parse(until.strip())));
    } catch (DateTimeException | NullPointerException ex) {
      return Optional.empty();
    }
  }

  public boolean contains(Instant moment) {
    LocalTime time = moment.atZone(zone).toLocalTime();
    if (from.equals(until)) return true;
    if (from.isBefore(until)) return !time.isBefore(from) && time.isBefore(until);
    return !time.isBefore(from) || time.isBefore(until);
  }

  @Override
  public String toString() {
    return from + "-" + until + " " + zone;
  }
}
