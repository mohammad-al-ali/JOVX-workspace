import '../../../core/utils/jovx_currency.dart';
import '../domain/notification_receipt.dart';

/// Texts of the member's notifications page: the inbox, the purchase chips and
/// the offer to turn the phone's notifications on (Arabic, RTL).
abstract final class JovxNotificationsStrings {
  // App bar.
  static const readAll = 'قراءة الكل';
  static const close = 'إغلاق';
  static const refreshTooltip = 'تحديث';

  // Day headers.
  static const today = 'اليوم';
  static const yesterday = 'أمس';
  static const thisWeek = 'هذا الأسبوع';
  static const older = 'أقدم';

  // States.
  static const empty = 'لا توجد إشعارات بعد.';
  static const loadFailed = 'تعذر تحميل الإشعارات حالياً.';
  static const retry = 'إعادة المحاولة';
  static const loadMore = 'عرض المزيد';

  // Time.
  static const justNow = 'الآن';

  /// How long ago [date] was at [now]; a date after a week.
  static String relative(DateTime date, DateTime now) {
    final diff = now.difference(date);
    final local = date.toLocal();
    if (diff.inMinutes < 1) return justNow;
    if (diff.inHours < 1) return 'منذ ${diff.inMinutes} د';
    if (diff.inDays < 1) return 'منذ ${diff.inHours} س';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  // Purchase notice. Only the numbers the server sent are formatted.
  static const _pound = 'ل.س';

  static String paid(int amount) => 'دفعت ${JovxCurrency.format(amount)} $_pound';

  static String saved(int amount) => 'وفّرت ${JovxCurrency.format(amount)} $_pound';

  /// The points chip; a family member never reads the points as his own.
  static String points(int points, NotificationPointsFor pointsFor) {
    final text = '+${JovxCurrency.format(points)} نقطة';
    return pointsFor == NotificationPointsFor.holder ? '$text لصاحب البطاقة' : text;
  }

  // The offer to turn the phone's notifications on.
  static const permissionTitle = 'فعّل الإشعارات';
  static const permissionBody = 'حتى يصلك توفيرك ونقاطك بعد كل شراء.';
  static const permissionEnable = 'تفعيل الإشعارات';
  static const permissionLater = 'ليس الآن';
  static const permissionOpenSettings = 'فتح إعدادات الهاتف';
  static const permissionSettingsHint = 'لم يُمنح الإذن بعد. فعّل الإشعارات من إعدادات الهاتف ثم عد إلى التطبيق.';
  static const permissionSettingsFailed = 'تعذر فتح إعدادات الهاتف. افتحها يدوياً وفعّل الإشعارات لتطبيق JOVX.';
  static const permissionEnabled = 'تم تفعيل الإشعارات.';
}
