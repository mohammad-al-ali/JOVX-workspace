import 'jovx_l10n.dart';

/// Texts of the "my location" row and page on the account screen (Arabic, RTL).
abstract final class JovxMemberLocationStrings {
  static String get title => jovxL10n.memberLocationTitle;
  static String get invite => jovxL10n.memberLocationInvite;
  static String lastUpdate(String dateTime) => jovxL10n.memberLocationLastUpdate(dateTime);

  static String get consentTitle => jovxL10n.memberLocationConsentTitle;
  static String get consentBody => jovxL10n.memberLocationConsentBody;
  static String get consentAccept => jovxL10n.memberLocationConsentAccept;
  static String get back => jovxL10n.commonBack;

  static String get saved => jovxL10n.memberLocationSaved;

  static String get save => jovxL10n.memberLocationSave;
  static String get noneTitle => jovxL10n.memberLocationNoneTitle;
  static String get savedTitle => jovxL10n.memberLocationSavedTitle;
  static const mapCredit = '© OpenStreetMap contributors';
  static String get update => jovxL10n.memberLocationUpdate;
  static String get delete => jovxL10n.memberLocationDelete;
  static String get deleteTitle => jovxL10n.memberLocationDeleteTitle;
  static String get deleteBody => jovxL10n.memberLocationDeleteBody;
  static String get deleteConfirm => jovxL10n.memberLocationDeleteConfirm;

  static String get loadFailed => jovxL10n.memberLocationLoadFailed;
  static String get retry => jovxL10n.commonRetry;

  static String get saveFailed => jovxL10n.memberLocationSaveFailed;
  static String get deleteFailed => jovxL10n.memberLocationDeleteFailed;
  static String get tooManyAttempts => jovxL10n.memberLocationTooManyAttempts;
  static String get waitAfterDelete => jovxL10n.memberLocationWaitAfterDelete;
}
