import 'jovx_l10n.dart';

/// Words of the sign-out confirmation (Arabic, RTL), for the member and the
/// partner.
abstract final class JovxSignOutStrings {
  static String get title => jovxL10n.signOutTitle;
  static String get body => jovxL10n.signOutBody;
  static String get confirm => jovxL10n.signOutConfirm;
  static String get cancel => jovxL10n.commonCancel;
}
