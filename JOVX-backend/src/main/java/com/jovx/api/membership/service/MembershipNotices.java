package com.jovx.api.membership.service;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.notifications.api.Notifier;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Map;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/** Membership notifications to the member, inside the caller's transaction. */
@Component
@Profile("local-postgres")
class MembershipNotices {
  static final ZoneId DAMASCUS = ZoneId.of("Asia/Damascus");
  private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyy/MM/dd");
  private final Notifier notifier;

  MembershipNotices(Notifier notifier) {
    this.notifier = notifier;
  }

  static String day(Instant at) {
    return DAY.format(at.atZone(DAMASCUS));
  }

  void sold(UUID member, String plan, Instant expires, Instant now) {
    notifier.notify(member, Notifier.MEMBERSHIP_RENEWED, LocalizedText.of("notification.membership.sold.title"),
        LocalizedText.of("notification.membership.sold.body", plan, day(expires)), Map.of(), now);
  }

  void renewed(UUID member, String plan, Instant expires, Instant now) {
    notifier.notify(member, Notifier.MEMBERSHIP_RENEWED, LocalizedText.of("notification.membership.renewed.title"),
        LocalizedText.of("notification.membership.renewed.body", plan, day(expires)), Map.of(), now);
  }

  /** Says nothing about the phone: the server knows nothing about it. */
  void offlineDeviceEnrolled(UUID account, Instant now) {
    notifier.notify(account, Notifier.OFFLINE_DEVICE_ENROLLED, LocalizedText.of("notification.offline-device.title"),
        LocalizedText.of("notification.offline-device.body"), Map.of(), now);
  }

  /** Neither the removed person nor the staff reason is named: the first is erased, the second is internal. */
  void familyAccountRemovedByStaff(UUID holder, Instant now) {
    notifier.notify(holder, Notifier.FAMILY_ACCOUNT_REMOVED, LocalizedText.of("notification.family-removed.title"),
        LocalizedText.of("notification.family-removed.body"), Map.of(), now);
  }

  /** False when nothing was raised (the kind is switched off). */
  boolean expiring(UUID member, Instant expires, boolean today, Instant now) {
    String key = today ? "notification.membership.expiring-today" : "notification.membership.expiring-soon";
    return notifier.notify(member, Notifier.MEMBERSHIP_EXPIRING,
        LocalizedText.of(key + ".title"), LocalizedText.of(key + ".body", day(expires)), Map.of(), now);
  }
}
