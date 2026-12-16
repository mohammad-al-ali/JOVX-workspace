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

  void sold(UUID member, String plan, Instant expires, Instant now) {
    notifier.notify(member, Notifier.MEMBERSHIP_RENEWED, "أهلًا بك في JOVX",
        "عضويتك «" + plan + "» فعّالة حتى " + day(expires) + ".", Map.of(), now);
  }

  void renewed(UUID member, String plan, Instant expires, Instant now) {
    notifier.notify(member, Notifier.MEMBERSHIP_RENEWED, "جُدّدت عضويتك",
        "عضويتك «" + plan + "» فعّالة الآن حتى " + day(expires) + ".", Map.of(), now);
  }

  /** Says nothing about the phone: the server knows nothing about it. */
  void offlineDeviceEnrolled(UUID account, Instant now) {
    notifier.notify(account, Notifier.OFFLINE_DEVICE_ENROLLED, "فُعّل رمز بطاقتك على هاتف جديد",
        "صار هذا الهاتف يعرض رمز بطاقتك دون اتصال. إن لم تكن أنت من فعل ذلك فسجّل الدخول من هاتفك من جديد ليتوقف"
            + " ذلك الهاتف فورًا، ثم تواصل مع JOVX لتغيير رقمك السري.",
        Map.of(), now);
  }

  /** Neither the removed person nor the staff reason is named: the first is erased, the second is internal. */
  void familyAccountRemovedByStaff(UUID holder, Instant now) {
    notifier.notify(holder, Notifier.FAMILY_ACCOUNT_REMOVED, "أُزيل حساب عائلي من عضويتك",
        "أزالت إدارة JOVX حسابًا عائليًا من عضويتك، وأصبحت خانته متاحة من جديد.", Map.of(), now);
  }

  /** False when nothing was raised (the kind is switched off). */
  boolean expiring(UUID member, Instant expires, boolean today, Instant now) {
    return notifier.notify(member, Notifier.MEMBERSHIP_EXPIRING,
        today ? "تنتهي عضويتك اليوم" : "تنتهي عضويتك بعد 7 أيام",
        (today ? "تنتهي عضويتك اليوم " : "تنتهي عضويتك في ") + day(expires)
            + ". جدّدها لدى JOVX لتبقى الخصومات والنقاط.",
        Map.of(), now);
  }
}
