package com.jovx.api.rewards.service;

import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.rewards.model.RewardModels.Reservation;
import java.time.Instant;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import java.util.Map;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/**
 * Notifications of the points store, raised inside the caller's own transaction so a notice commits or rolls back
 * with the change it reports. They go to the card holder only and carry at most the product name, never any other member's data.
 * The cancellation notice also carries the reason administration wrote (owner decision 2026-12-19).
 */
@Component
@Profile("local-postgres")
class RewardEvents {
  private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyy/MM/dd");
  private final Notifier notifier;

  RewardEvents(Notifier notifier) {
    this.notifier = notifier;
  }

  void reserved(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_RESERVED, "تم حجز مكافأتك",
        "استلم «" + r.productName() + "» قبل نهاية يوم " + day(r) + ".", data(r), now);
  }

  void reminder(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_REMINDER, "لا تنسَ مكافأتك",
        "آخر يوم لاستلام «" + r.productName() + "» هو " + day(r) + ".",
        data(r), now);
  }

  void expired(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_EXPIRED, "انتهى وقت الاستلام",
        "لم تستلم «" + r.productName() + "» في موعده، ولن تعود النقاط إلى رصيدك.", data(r), now);
  }

  void delivered(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_DELIVERED, "تم استلام مكافأتك",
        "لقد استلمت «" + r.productName() + "».", data(r), now);
  }

  void cancelled(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_CANCELLED, "تم إلغاء حجزك",
        "لقد عادت " + String.format(Locale.ROOT, "%,d", r.pointsPaid()) + " نقطة إلى رصيدك."
            + (r.cancelReason() == null ? "" : " السبب: " + r.cancelReason()), data(r), now);
  }

  private static String day(Reservation r) {
    return DAY.format(r.lastDay());
  }

  private static Map<String, String> data(Reservation r) {
    return Map.of("reservationId", r.id().toString());
  }
}
