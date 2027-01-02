import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

enum JovxAppLanguage { ar, ku, en }

/// The languages a person can choose. Kurdish and English cover only the entry screens so far,
/// so they are not offered; add them back here once their .arb files are complete. With one
/// language every choice of language disappears from the app.
const jovxOfferedLanguages = <JovxAppLanguage>[JovxAppLanguage.ar];

bool get jovxOffersLanguageChoice => jovxOfferedLanguages.length > 1;

extension JovxAppLanguageX on JovxAppLanguage {
  String get code => switch (this) {
        JovxAppLanguage.ar => 'ar',
        JovxAppLanguage.ku => 'ku',
        JovxAppLanguage.en => 'en',
      };

  String get selectorLabel => switch (this) {
        JovxAppLanguage.ar => 'عربي',
        JovxAppLanguage.ku => 'Kurdî',
        JovxAppLanguage.en => 'English',
      };

  /// As the language's .arb file says, so a new script needs no code.
  TextDirection get textDirection =>
      lookupAppLocalizations(Locale(code)).textDirection == 'ltr' ? TextDirection.ltr : TextDirection.rtl;

  /// Flutter Material does not ship built-in Kurdish Material localizations.
  /// Entry copy is localized by JOVX, while Material chrome safely uses
  /// English for Kurdish until a reviewed custom Material delegate is added.
  Locale get materialLocale =>
      this == JovxAppLanguage.ar ? const Locale('ar') : const Locale('en');
}

abstract final class JovxLanguageCodec {
  static JovxAppLanguage fromCode(String? code) => switch (code) {
        'ku' => JovxAppLanguage.ku,
        'en' => JovxAppLanguage.en,
        _ => JovxAppLanguage.ar,
      };
}

class JovxEntryStrings {
  final JovxAppLanguage language;
  const JovxEntryStrings(this.language);

  AppLocalizations get _t => lookupAppLocalizations(Locale(language.code));

  String get updateAvailableTitle => _t.entryUpdateAvailableTitle;
  String get updateRequiredTitle => _t.entryUpdateRequiredTitle;
  String get updateRequiredBody => _t.entryUpdateRequiredBody;
  /// A version number kept left to right inside right-to-left text, so
  /// `1.2.3+2004` is not shown back to front.
  String _leftToRight(String value) => '\u2066$value\u2069';

  String updateVersionLine(String version, int megabytes) => _t.entryUpdateVersionLine(_leftToRight(version), megabytes);
  String get updatePageTitle => _t.entryUpdatePageTitle;
  String updateInstalledVersion(String version) =>
      _t.entryUpdateInstalledVersion(_leftToRight(version));
  String get updateChecking => _t.entryUpdateChecking;
  String get updateUpToDate => _t.entryUpdateUpToDate;
  String get updateCheckAgain => _t.entryUpdateCheckAgain;
  String get updateCheckFailed => _t.entryUpdateCheckFailed;
  String get updateDownloadingTitle =>
      _t.entryUpdateDownloadingTitle;
  String updateRequiredAfter(DateTime date) {
    String two(int part) => part.toString().padLeft(2, '0');
    final day = '${two(date.day)}/${two(date.month)}/${date.year}';
    return _t.entryUpdateRequiredAfter(day);
  }

  String get updateNow => _t.entryUpdateNow;
  String get updateLater => _t.entryUpdateLater;
  String get updateRetry => _t.entryUpdateRetry;
  String get updateOpenInBrowser =>
      _t.entryUpdateOpenInBrowser;
  String get updateResume => _t.entryUpdateResume;
  String updateDownloaded(int percent, int done, int total) => _t.entryUpdateDownloaded(done, total, percent);
  String get updateDownloadHint => _t.entryUpdateDownloadHint;
  String updateKept(int done, int total) => _t.entryUpdateKept(done, total);
  String get updateInstallHint => _t.entryUpdateInstallHint;
  String get updateFailedNetwork => _t.entryUpdateFailedNetwork;
  String get updateFailedIntegrity => _t.entryUpdateFailedIntegrity;
  String get updateCancel => _t.entryUpdateCancel;
  String get updateFailedTimeout => _t.entryUpdateFailedTimeout;
  String get updateFailedOffline => _t.entryUpdateFailedOffline;
  String get updateFailedTooLarge => _t.entryUpdateFailedTooLarge;
  String get updateFailedStorage => _t.entryUpdateFailedStorage;
  String get updateFailedInstall => _t.entryUpdateFailedInstall;

  String get onboardingOneTitle => _t.entryOnboardingOneTitle;

  String get onboardingOneBody => _t.entryOnboardingOneBody;

  String get onboardingTwoTitle => _t.entryOnboardingTwoTitle;

  String get onboardingTwoBody => _t.entryOnboardingTwoBody;

  String get assistantNasef => _t.entryAssistantNasef;
  String get assistantAbuWatan => _t.entryAssistantAbuWatan;
  String get assistantNasefBlurb => _t.entryAssistantNasefBlurb;
  String get assistantAbuWatanBlurb => _t.entryAssistantAbuWatanBlurb;
  String get chooseAssistantFirst => _t.entryChooseAssistantFirst;

  String adoptAssistant(String name) => _t.entryAdoptAssistant(name);

  String get onboardingThreeTitle => _t.entryOnboardingThreeTitle;

  String get onboardingThreeBody => _t.entryOnboardingThreeBody;

  String get next => _t.entryNext;
  String get start => _t.entryStart;
  String get headlineStart => _t.entryHeadlineStart;
  String get headlineHighlight => _t.entryHeadlineHighlight;
  String get artworkDiscovery => _t.entryArtworkDiscovery;
  String get artworkRewards => _t.entryArtworkRewards;
  String get skip => _t.entrySkip;
  String get savedSoFar => _t.entrySavedSoFar;
  String get savedAmount => _t.entrySavedAmount;
  String get familyIncluded => _t.entryFamilyIncluded;
  String get pointsLabel => _t.entryPointsLabel;
  String get rewardsLabel => _t.entryRewardsLabel;

  String get loginTagline => _t.entryLoginTagline;
  String get scanCard => _t.entryScanCard;
  String get loginHeroBenefits => _t.entryLoginHeroBenefits;
  String get phoneLogin => _t.entryPhoneLogin;
  String get orMembershipData => _t.entryOrMembershipData;
  /// The phone sign-in button: card holders and partners use the same one.
  String get memberLogin => _t.entryMemberLogin;
  String get identifier => _t.entryIdentifier;
  String get pin => _t.entryPin;
  String get showPin => _t.entryShowPin;
  String get hidePin => _t.entryHidePin;
  String get forgotPin => _t.entryForgotPin;
  String get loginError => _t.entryLoginError;

  String get loginInvalidCredentials => _t.entryLoginInvalidCredentials;
  String get cardLoginInvalidPin => _t.entryCardLoginInvalidPin;
  String get cardLoginSuspended => _t.cardClaimProblemSuspended;
  String loginLocked(int? minutes) => minutes == null
      ? _t.entryLoginLocked
      : _t.entryLoginLockedMinutes(minutes);
  String loginRateLimited(int? minutes) => minutes == null
      ? _t.entryLoginRateLimited
      : _t.entryLoginRateLimitedMinutes(minutes);
  String get loginNotAMember => _t.entryLoginNotAMember;
  String get loginNotAFamilyAccount => _t.entryLoginNotAFamilyAccount;
  String get familyLoginInvalidCredentials => _t.entryFamilyLoginInvalidCredentials;

  String get familySignInTitle => _t.entryFamilySignInTitle;
  String get familySignInHeading => _t.entryFamilySignInHeading;
  String get familySignInBody => _t.entryFamilySignInBody;
  String get familySignInPhone => _t.entryFamilySignInPhone;
  String get familySignInPhoneExample => '0987 654 321';

  /// The `+963` is isolated left to right so the plus stays in front of it in Arabic.
  String get familySignInPhoneHelp => _t.entryFamilySignInPhoneHelp;
  String get familySignInPin => _t.entryFamilySignInPin;
  String get familySignInSubmit => _t.entryFamilySignInSubmit;
  String get familySignInIncomplete => _t.entryFamilySignInIncomplete;
  String get signInIncomplete => _t.entrySignInIncomplete;
  String get familySignInForgotPin => _t.entryFamilySignInForgotPin;

  String get loginNetwork => _t.entryLoginNetwork;
  String get loginTryAgain => _t.entryLoginTryAgain;
  String get signInMethodUnavailable => _t.entrySignInMethodUnavailable;
  String get sessionExpired => _t.entrySessionExpired;

  String get otherLoginOptions => _t.entryOtherLoginOptions;
  String get otherLoginHint => _t.entryOtherLoginHint;
  String get chooseLoginType => _t.entryChooseLoginType;
  String get familyMember => _t.entryFamilyMember;
  String get familyMemberHint => _t.entryFamilyMemberHint;
  String get guest => _t.entryGuest;
  String get guestHint => _t.entryGuestHint;
  String get partner => _t.entryPartner;
  String get partnerHint => _t.entryPartnerHint;
  String get courier => _t.entryCourier;
  String get courierHint => _t.entryCourierHint;
}
