package com.jovx.api.rewards.service;

import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.rewards.model.RewardModels.Reservation;
import java.time.Instant;
import java.util.Map;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/**
 * Notifications of the points store, raised inside the caller's own transaction so a notice commits or rolls back
 * with the change it reports. They go to the card holder only and carry the product name, never any other member's data.
 * The cancellation notice also carries the reason administration wrote (owner decision 2026-12-19).
 */
@Component
@Profile("local-postgres")
class RewardEvents {
  private final Notifier notifier;

  RewardEvents(Notifier notifier) {
    this.notifier = notifier;
  }

  void reserved(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_RESERVED, "تم حجز مكافأتك",
        "حجزت «" + r.productName() + "» مقابل " + r.pointsPaid() + " نقطة. استلمها من " + r.pickupPlace()
            + " حتى نهاية يوم " + r.lastDay() + ".", data(r), now);
  }

  void reminder(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_REMINDER, "تذكير باستلام مكافأتك",
        "آخر يوم لاستلام «" + r.productName() + "» هو " + r.lastDay() + ". استلمها من " + r.pickupPlace() + ".",
        data(r), now);
  }

  void expired(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_EXPIRED, "انتهت مهلة استلام مكافأتك",
        "انتهت مهلة استلام «" + r.productName() + "» ولا تُعاد النقاط المدفوعة.", data(r), now);
  }

  void delivered(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_DELIVERED, "تم تسليم مكافأتك",
        "تم تسليمك «" + r.productName() + "». نتمنى لك الاستفادة منها.", data(r), now);
  }

  void cancelled(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_CANCELLED, "أُلغي حجزك",
        "ألغت الإدارة حجز «" + r.productName() + "» وأُعيدت " + r.pointsPaid() + " نقطة إلى رصيدك."
            + (r.cancelReason() == null ? "" : " السبب: " + r.cancelReason()), data(r), now);
  }

  private static Map<String, String> data(Reservation r) {
    return Map.of("reservationId", r.id().toString());
  }
}
