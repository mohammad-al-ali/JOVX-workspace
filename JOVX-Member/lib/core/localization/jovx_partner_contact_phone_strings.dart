import 'jovx_l10n.dart';

/// Texts of the partner's contact phone section in the partner profile
/// (Arabic, RTL). The number members open on WhatsApp, owner only.
abstract final class JovxPartnerContactPhoneStrings {
  static String get title => jovxL10n.partnerContactPhoneTitle;
  static String get explanation =>
      jovxL10n.partnerContactPhoneExplanation;

  static String get noneTitle => jovxL10n.partnerContactPhoneNoneTitle;
  static String get noneHint => jovxL10n.partnerContactPhoneNoneHint;

  static String get edit => jovxL10n.partnerContactPhoneEdit;
  static String get add => jovxL10n.partnerContactPhoneAdd;
  static String get save => jovxL10n.partnerContactPhoneSave;
  static String get cancel => jovxL10n.commonCancel;
  static String get clear => jovxL10n.partnerContactPhoneClear;
  static String get fieldLabel => jovxL10n.partnerContactPhoneFieldLabel;
  static String get fieldHelper => jovxL10n.partnerContactPhoneFieldHelper;

  static String get saved => jovxL10n.partnerContactPhoneSaved;
  static String get cleared => jovxL10n.partnerContactPhoneCleared;
  static String get retry => jovxL10n.commonRetry;

  static String get invalidPhone => jovxL10n.partnerContactPhoneInvalidPhone;
  static String get loadFailed => jovxL10n.partnerContactPhoneLoadFailed;
  static String get saveFailed => jovxL10n.partnerContactPhoneSaveFailed;
  static String get forbidden => jovxL10n.partnerContactPhoneForbidden;
  static String get signedOut => jovxL10n.sessionSignInExpired;
  static String get network => jovxL10n.partnerContactPhoneNetwork;
}
