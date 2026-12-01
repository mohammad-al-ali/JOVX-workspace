package com.jovx.api.partners.api;

import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;

/**
 * The calendar the partners module and its neighbours use for "today": Damascus. A tier lasts through the whole of
 * its last day here, and the daily order of featured partners and of the Home discounts turns at Damascus midnight.
 */
public final class PartnerTime {
  private PartnerTime() {}

  public static final ZoneId ZONE = ZoneId.of("Asia/Damascus");

  /** Today's date in Damascus from the injected clock (never the database clock). */
  public static LocalDate today(Clock clock) {
    return LocalDate.ofInstant(clock.instant(), ZONE);
  }
}
