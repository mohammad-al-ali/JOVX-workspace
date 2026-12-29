import 'jovx_l10n.dart';

/// Texts of the partner sign-in screen and of the partner screens that have not
/// moved to the new server yet (Arabic, RTL).
abstract final class JovxPartnerAuthStrings {
  static String get appBarTitle => jovxL10n.partnerAuthAppBarTitle;
  static String get introEyebrow => jovxL10n.partnerAuthIntroEyebrow;
  static String get introTitle => jovxL10n.partnerAuthIntroTitle;
  static String get introSubtitle => jovxL10n.partnerAuthIntroSubtitle;
  static String get phoneLabel => jovxL10n.partnerAuthPhoneLabel;
  static String get pinLabel => jovxL10n.cardClaimPinLabel;
  static String get forgotPin => jovxL10n.partnerAuthForgotPin;
  static String get forgotPinBody => jovxL10n.partnerAuthForgotPinBody;
  static String get close => jovxL10n.commonClose;
  static String get signIn => jovxL10n.partnerAuthSignIn;
  static String get signingIn => jovxL10n.partnerAuthSigningIn;
  static String get activateFirstTime => jovxL10n.partnerAuthActivateFirstTime;
  static String get activated => jovxL10n.partnerAuthActivated;

  static String get defaultPartnerName => jovxL10n.commonPartnerFallback;
  static String get defaultMemberName => jovxL10n.commonMemberFallback;
  static String get defaultBranchName => jovxL10n.partnerAuthDefaultBranchName;

  static String get invalidPhone => jovxL10n.partnerAuthInvalidPhone;
  static String get invalidPin => jovxL10n.partnerAuthInvalidPin;

  static String get invalidCredentials => jovxL10n.partnerAuthInvalidCredentials;
  static String get notAPartner => jovxL10n.partnerAuthNotAPartner;
  static String get network => jovxL10n.partnerAuthNetwork;
  static String get unknown => jovxL10n.partnerAuthUnknown;

  static String locked(int? minutes) => minutes == null
      ? jovxL10n.partnerAuthLockedNoTime
      : jovxL10n.partnerAuthLocked(minutes);

  static String rateLimited(int? minutes) =>
      minutes == null ? jovxL10n.partnerAuthRateLimited : jovxL10n.partnerAuthRateLimitedAfter(minutes);

  /// A partner screen that still talks to the old server cannot be used with the
  /// new sign-in until its own migration.
  static String get featureNotMigrated => jovxL10n.partnerAuthFeatureNotMigrated;
}
