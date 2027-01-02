package com.jovx.api.membership.service;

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

  void sold(UUID member, Instant now) {
    notifier.notify(member, Notifier.MEMBERSHIP_RENEWED, "أهلًا بك في JOVX",
        "لقد بدأت عضويتك.", Map.of(), now);
  }

  void renewed(UUID member, Instant expires, Instant now) {
    notifier.notify(member, Notifier.MEMBERSHIP_RENEWED, "تم تجديد عضويتك",
        "عضويتك مستمرة حتى " + day(expires) + ".", Map.of(), now);
  }

  /** Says nothing about the phone: the server knows nothing about it. */
  void offlineDeviceEnrolled(UUID account, Instant now) {
    notifier.notify(account, Notifier.OFFLINE_DEVICE_ENROLLED, "بطاقتك على هاتف جديد",
        "إذا لم تكن أنت، سجّل الدخول من هاتفك فورًا وتواصل معنا.",
        Map.of(), now);
  }

  /** Neither the removed person nor the staff reason is named: the first is erased, the second is internal. */
  void familyAccountRemovedByStaff(UUID holder, Instant now) {
    notifier.notify(holder, Notifier.FAMILY_ACCOUNT_REMOVED, "حذف حساب عائلي",
        "حذفت الإدارة حسابًا من عائلتك. يمكنك إضافة شخص آخر.", Map.of(), now);
  }

  /** False when nothing was raised (the kind is switched off). */
  boolean expiring(UUID member, boolean today, Instant now) {
    return notifier.notify(member, Notifier.MEMBERSHIP_EXPIRING,
        today ? "عضويتك تنتهي اليوم" : "عضويتك تنتهي بعد 7 أيام",
        "جدّد عضويتك لتستمر خصوماتك.", Map.of(), now);
  }
}
