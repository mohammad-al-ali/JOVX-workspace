package com.jovx.api.rewards.service;

import com.jovx.api.common.i18n.LocalizedText;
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
    notifier.notify(r.memberAccount(), Notifier.REWARD_RESERVED, LocalizedText.of("notification.reward.reserved.title"),
        LocalizedText.of("notification.reward.reserved.body", r.productName(), r.pointsPaid(), r.pickupPlace(), r.lastDay()),
        data(r), now);
  }

  void reminder(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_REMINDER, LocalizedText.of("notification.reward.reminder.title"),
        LocalizedText.of("notification.reward.reminder.body", r.productName(), r.lastDay(), r.pickupPlace()), data(r), now);
  }

  void expired(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_EXPIRED, LocalizedText.of("notification.reward.expired.title"),
        LocalizedText.of("notification.reward.expired.body", r.productName()), data(r), now);
  }

  void delivered(Reservation r, Instant now) {
    notifier.notify(r.memberAccount(), Notifier.REWARD_DELIVERED, LocalizedText.of("notification.reward.delivered.title"),
        LocalizedText.of("notification.reward.delivered.body", r.productName()), data(r), now);
  }

  void cancelled(Reservation r, Instant now) {
    var body = r.cancelReason() == null
        ? LocalizedText.of("notification.reward.cancelled.body", r.productName(), r.pointsPaid())
        : LocalizedText.of("notification.reward.cancelled.body.with-reason", r.productName(), r.pointsPaid(), r.cancelReason());
    notifier.notify(r.memberAccount(), Notifier.REWARD_CANCELLED, LocalizedText.of("notification.reward.cancelled.title"), body,
        data(r), now);
  }

  private static Map<String, String> data(Reservation r) {
    return Map.of("reservationId", r.id().toString());
  }
}
