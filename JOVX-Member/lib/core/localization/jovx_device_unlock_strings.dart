import 'jovx_l10n.dart';

/// Texts of opening the app with the phone's own security (Arabic, RTL).
abstract final class JovxDeviceUnlockStrings {
  static String get title => jovxL10n.deviceUnlockTitle;
  static String get note => jovxL10n.deviceUnlockNote;
  static String get reason => jovxL10n.deviceUnlockReason;
  static String get retry => jovxL10n.deviceUnlockRetry;
  static String get usePin => jovxL10n.deviceUnlockUsePin;
}
