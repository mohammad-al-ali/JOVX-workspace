import '../../../core/utils/jovx_currency.dart';
import '../domain/notification_receipt.dart';
import '../../../core/localization/jovx_l10n.dart';

/// Texts of the member's notifications page: the inbox, the purchase chips and
/// the offer to turn the phone's notifications on (Arabic, RTL).
abstract final class JovxNotificationsStrings {
  // App bar.
  static String get readAll => jovxL10n.notificationsReadAll;
  static String get close => jovxL10n.commonClose;
  static String get refreshTooltip => jovxL10n.notificationsRefreshTooltip;

  // Day headers.
  static String get today => jovxL10n.notificationsToday;
  static String get yesterday => jovxL10n.notificationsYesterday;
  static String get thisWeek => jovxL10n.notificationsThisWeek;
  static String get older => jovxL10n.notificationsOlder;

  // States.
  static String get empty => jovxL10n.notificationsEmpty;
  static String get loadFailed => jovxL10n.notificationsLoadFailed;
  static String get retry => jovxL10n.commonRetry;
  static String get loadMore => jovxL10n.notificationsLoadMore;

  // Time.
  static String get justNow => jovxL10n.notificationsJustNow;

  /// How long ago [date] was at [now]; a date after a week.
  static String relative(DateTime date, DateTime now) {
    final diff = now.difference(date);
    final local = date.toLocal();
    if (diff.inMinutes < 1) return justNow;
    if (diff.inHours < 1) return jovxL10n.notificationsMinutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return jovxL10n.notificationsRelative(diff.inHours);
    if (diff.inDays < 7) return jovxL10n.notificationsDaysAgo(diff.inDays);
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  // Purchase notice. Only the numbers the server sent are formatted.
  static String get _pound => jovxL10n.commonCurrencySyp;

  static String paid(int amount) => jovxL10n.notificationsPaid(JovxCurrency.format(amount), _pound);

  static String saved(int amount) => jovxL10n.notificationsSaved(JovxCurrency.format(amount), _pound);

  /// The points chip; a family member never reads the points as his own.
  static String points(int points, NotificationPointsFor pointsFor) {
    final text = jovxL10n.notificationsPointsPlus(JovxCurrency.format(points));
    return pointsFor == NotificationPointsFor.holder ? jovxL10n.notificationsPoints(text) : text;
  }

  // The offer to turn the phone's notifications on.
  static String get permissionTitle => jovxL10n.notificationsPermissionTitle;
  static String get permissionBody => jovxL10n.notificationsPermissionBody;
  static String get permissionEnable => jovxL10n.notificationsPermissionEnable;
  static String get permissionLater => jovxL10n.notificationsPermissionLater;
  static String get permissionOpenSettings => jovxL10n.notificationsPermissionOpenSettings;
  static String get permissionSettingsHint => jovxL10n.notificationsPermissionSettingsHint;
  static String get permissionSettingsFailed => jovxL10n.notificationsPermissionSettingsFailed;
  static String get permissionEnabled => jovxL10n.notificationsPermissionEnabled;
}
