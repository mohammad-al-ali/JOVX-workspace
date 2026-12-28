import 'jovx_l10n.dart';

/// Texts of the member's PIN change and forgotten-PIN reset (Arabic, RTL).
abstract final class JovxSecurityStrings {
  static String get changePinTitle => jovxL10n.securityChangePinTitle;
  static String get changePinSubtitle => jovxL10n.securityChangePinSubtitle;
  static String get changePinIntro => jovxL10n.securityChangePinIntro;
  static String get currentPin => jovxL10n.securityCurrentPin;
  static String get newPin => jovxL10n.securityNewPin;
  static String get confirmPin => jovxL10n.securityConfirmPin;
  static String get save => jovxL10n.securitySave;
  static String get cancel => jovxL10n.commonCancel;
  static String get ok => jovxL10n.securityOk;

  static String get forgotPin => jovxL10n.securityForgotPin;
  static String get forgotTitle => jovxL10n.securityForgotTitle;
  static String get forgotIntro => jovxL10n.securityForgotIntro;
  static String get recoveryCode => jovxL10n.securityRecoveryCode;
  static const recoveryCodeHint = 'RC-XXXX-XXXX-XXXX';
  static String get resetAction => jovxL10n.securityResetAction;

  static String get doneTitle => jovxL10n.securityDoneTitle;
  static String get doneNote => jovxL10n.securityDoneNote;
  static String get resetDoneNote => jovxL10n.securityResetDoneNote;

  static String get safetyNote =>
      jovxL10n.securitySafetyNote;

  static String get required => jovxL10n.securityRequired;
  static String get pinSixDigits => jovxL10n.securityPinSixDigits;
  static String get pinMismatch => jovxL10n.securityPinMismatch;
  static String get pinSameAsCurrent => jovxL10n.securityPinSameAsCurrent;

  static String get currentPinIncorrect => jovxL10n.securityCurrentPinIncorrect;
  static String get invalidPin => jovxL10n.securityInvalidPin;
  static String get invalidRecovery => jovxL10n.securityInvalidRecovery;
  static String get locked => jovxL10n.securityLocked;
  static String get rateLimited => jovxL10n.securityRateLimited;
  static String get busy => jovxL10n.securityBusy;
  static String get sessionEnded => jovxL10n.sessionSignInExpired;
  static String get network => jovxL10n.securityNetwork;
  static String get unknown => jovxL10n.securityUnknown;
}
