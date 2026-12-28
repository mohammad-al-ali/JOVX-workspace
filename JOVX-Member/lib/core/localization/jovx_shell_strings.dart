import 'jovx_l10n.dart';

/// Words of the member shell's bottom bar (Arabic, RTL).
abstract final class JovxShellStrings {
  /// Label of the fifth bar button. It announces a coming feature and opens no
  /// page (owner, 2026-12-15).
  static String get watchEarnLabel => jovxL10n.shellWatchEarnLabel;

  /// The notice a tap on that button shows; it mirrors the «امسح واربح»
  /// card's notice.
  static String get watchEarnComingSoon =>
      jovxL10n.shellWatchEarnComingSoon;

  /// Tooltip of the account icon in the top bar of every member page.
  static String get accountTooltip => jovxL10n.shellAccountTooltip;

  /// Title of the notifications page.
  static String get notificationsTitle => jovxL10n.shellNotificationsTitle;

  /// Tooltip of the notifications bell in the top bar.
  static String get notificationsTooltip => jovxL10n.shellNotificationsTooltip;

  /// Tooltip of the bar's back button.
  static String get backTooltip => jovxL10n.commonBack;

  /// What the bell says to a guest, who has no notifications.
  static String get notificationsGuestNotice =>
      jovxL10n.shellNotificationsGuestNotice;
}
