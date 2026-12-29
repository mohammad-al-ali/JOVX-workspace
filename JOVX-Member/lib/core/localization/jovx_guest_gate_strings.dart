import 'jovx_l10n.dart';

/// Words of the visitor's gate: the one sheet every member-only action opens
/// for a signed-out visitor, the card tab's invitation and the guest profile's
/// extra button (Arabic, RTL).
abstract final class JovxGuestGateStrings {
  /// Title of the shared sheet.
  static String get sheetTitle => jovxL10n.guestGateSheetTitle;

  /// One sentence about what membership gives.
  static String get sheetBody =>
      jovxL10n.guestGateSheetBody;

  /// Opens the card activation screen.
  static String get activateCard => jovxL10n.guestGateActivateCard;

  /// Opens the sign-in screen.
  static String get signIn => jovxL10n.guestGateSignIn;

  /// Title of the card tab's invitation.
  static String get cardInviteTitle => jovxL10n.guestGateCardInviteTitle;

  /// Text of the card tab's invitation.
  static String get cardInviteBody =>
      jovxL10n.guestGateCardInviteBody;

  /// Shown instead of the card code when the account signs out under the sheet.
  static String get cardSheetSignedOut => jovxL10n.guestGateCardSheetSignedOut;

  /// Tooltip of a heart that a visitor cannot use.
  static String get heartTooltip => jovxL10n.guestGateHeartTooltip;

  // The guest's profile page.
  static String get profileTitle => jovxL10n.guestGateProfileTitle;
  static String get profileBody =>
      jovxL10n.guestGateProfileBody;
  static String get profileSignIn => jovxL10n.guestGateProfileSignIn;
  static String get profilePrivacyTitle => jovxL10n.guestGateProfilePrivacyTitle;
  static String get profilePrivacySubtitle => jovxL10n.guestGateProfilePrivacySubtitle;
  static String get profileSupportTitle => jovxL10n.commonCustomerService;
  static String get profileSupportSubtitle => jovxL10n.guestGateProfileSupportSubtitle;
}
