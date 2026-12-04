package com.jovx.api.partners.model;

import com.jovx.api.partners.api.PartnerTime;
import com.jovx.api.partners.model.PartnerModels.StoreHours;
import java.time.Clock;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;

/**
 * Pure "open now" rule of the public stores list (owner decisions 2026-12-04). Hours are Damascus local time, one row
 * per ISO weekday (1 = Monday ... 7 = Sunday). No clock of its own: callers pass the time.
 *
 * <ul>
 *   <li>The opening time is included and the closing time is not: a store open 09:00-17:00 is open at 09:00 and closed
 *       at 17:00.
 *   <li>A closing time before the opening time passes midnight: the store is open from opensAt on that day until
 *       closesAt on the next day, so just after midnight the previous day's late hours count.
 *   <li>A closed day, and a weekday with no row, gives no hours that day.
 *   <li>A store with no hours at all is never open now.
 *   <li>opensAt equal to closesAt cannot be saved (the server answers INVALID_STORE_HOURS and the database refuses it,
 *       V8 {@code partner_store_hours_chk_times}); should such a row exist anyway it gives no hours that day.
 * </ul>
 */
public final class StoreOpening {
  private StoreOpening() {}

  /** Open at the injected clock's instant, read on the Damascus calendar. */
  public static boolean openNow(List<StoreHours> week, Clock clock) {
    return openAt(week, LocalDateTime.ofInstant(clock.instant(), PartnerTime.ZONE));
  }

  /** Open at the given Damascus local date and time. */
  public static boolean openAt(List<StoreHours> week, LocalDateTime damascus) {
    if (week == null || week.isEmpty()) return false;
    int today = damascus.getDayOfWeek().getValue();
    int yesterday = today == 1 ? 7 : today - 1;
    LocalTime time = damascus.toLocalTime();
    for (var day : week) {
      if (day.closed() || day.opensAt() == null || day.closesAt() == null) continue;
      LocalTime opens = day.opensAt(), closes = day.closesAt();
      if (opens.equals(closes)) continue;
      boolean overnight = closes.isBefore(opens);
      if (day.weekday() == today) {
        if (overnight ? !time.isBefore(opens) : !time.isBefore(opens) && time.isBefore(closes)) return true;
      }
      if (day.weekday() == yesterday && overnight && time.isBefore(closes)) return true;
    }
    return false;
  }
}
