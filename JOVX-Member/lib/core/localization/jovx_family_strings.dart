import 'jovx_l10n.dart';

/// Texts of the family screens and the family part of the card screen (Arabic, RTL).
abstract final class JovxFamilyStrings {
  static String get title => jovxL10n.familyTitle;

  // The account page of a family account (its own details are on the family page).
  static String get accountPrivacyTitle => jovxL10n.familyAccountPrivacyTitle;
  static String get accountPrivacySubtitle => jovxL10n.familyAccountPrivacySubtitle;
  static String get refresh => jovxL10n.familyRefresh;
  static String get back => jovxL10n.commonBack;
  static String get retry => jovxL10n.commonRetry;
  static String get cancel => jovxL10n.commonCancel;
  static String get loadFailed => jovxL10n.familyLoadFailed;
  static String get loadCardFailed => jovxL10n.familyLoadCardFailed;
  static String get cardSessionEnded => jovxL10n.familyCardSessionEnded;
  static String get cardConnection => jovxL10n.familyCardConnection;

  static String get walletTitleHolder => jovxL10n.familyWalletTitleHolder;
  static String get familySavings => jovxL10n.familySavings;
  static String get familyPoints => jovxL10n.familyPoints;

  static String seatsUsed(int used, int slots) => jovxL10n.familySeatsUsed(used, slots);

  /// The seats line above the holder's list: how many are taken and how many are left.
  static String seatsLeft(int used, int slots) =>
      used >= slots ? jovxL10n.familySeatsLeft(used, slots) : jovxL10n.familySeatsLeftSummary(used, slots, slots - used);
  static String money(String amount) => jovxL10n.familyMoney(amount);

  static String get membersTitle => jovxL10n.familyMembersTitle;
  static String get membersNote =>
      jovxL10n.familyMembersNote;
  static String get emptyBody => jovxL10n.familyEmptyBody;
  static String get add => jovxL10n.familyAdd;
  static String get freeSeat => jovxL10n.familyFreeSeat;
  static String get seatsFull => jovxL10n.familySeatsFull;
  static String get noSeats => jovxL10n.familyNoSeats;
  /// The link of the card tab's family card: opens the family page.
  static String get cardSettings => jovxL10n.familyCardSettings;

  /// The badge of a member on the card tab: every listed account can sign in.
  static String get memberActive => jovxL10n.familyMemberActive;

  /// The unit next to a member's points under his name.
  static String get pointsUnit => jovxL10n.familyPointsUnit;
  static String get cardEmptyHolder => jovxL10n.familyCardEmptyHolder;
  static String get memberDefaultName => jovxL10n.familyMemberDefaultName;
  static String addedOn(String date) => jovxL10n.familyAddedOn(date);
  static String get resetPin => jovxL10n.familyResetPin;
  static String get remove => jovxL10n.familyRemove;
  static String get pinChanged => jovxL10n.familyPinChanged;

  static String get removeAction => jovxL10n.familyRemoveAction;
  static String removeTitle(String name) => jovxL10n.familyRemoveTitle(name);
  static String get removeBody =>
      jovxL10n.familyRemoveBody;
  static String get removed => jovxL10n.familyRemoved;

  static String get addTitle => jovxL10n.familyAddTitle;
  static String get addIntro => jovxL10n.familyAddIntro;
  static String get name => jovxL10n.familyName;
  static String get phone => jovxL10n.familyPhone;
  static const phoneExample = '0987 654 321';

  /// The `+963` is isolated left to right so the plus stays in front of it.
  static String get phoneHelp => jovxL10n.familyPhoneHelp;
  static String get pin => jovxL10n.familyPin;
  static String get showPin => jovxL10n.familyShowPin;
  static String get hidePin => jovxL10n.familyHidePin;
  static String get create => jovxL10n.familyCreate;
  static String get creating => jovxL10n.familyCreating;
  static String get creatingNote => jovxL10n.familyCreatingNote;
  static String get resetTitle => jovxL10n.familyResetTitle;
  static String get resetNote => jovxL10n.familyResetNote;
  static String get save => jovxL10n.familySave;
  static String get saving => jovxL10n.familySaving;
  static String get fillAll => jovxL10n.familyFillAll;
  static String get nameRequired => jovxL10n.familyNameRequired;
  static String get phoneRequired => jovxL10n.familyPhoneRequired;
  static String get pinInvalid => jovxL10n.familyPinInvalid;

  static String createdTitle(String name) => jovxL10n.familyCreatedTitle(name);
  static String get createdPhone => jovxL10n.familyCreatedPhone;
  static String get createdPin => jovxL10n.familyCreatedPin;
  static String get createdNote =>
      jovxL10n.familyCreatedNote;
  static String get done => jovxL10n.familyDone;

  // What a family member (not the card holder) may not do: the shared sheet
  // «لصاحب البطاقة فقط», his profile, points, card tab and Home.
  static String get holderOnlyTitle => jovxL10n.familyHolderOnlyTitle;
  static String get holderOnlyBody =>
      jovxL10n.familyHolderOnlyBody;
  static String get holderOnlyClose => jovxL10n.familyHolderOnlyClose;

  /// The one sentence beside the family member's own points on every screen
  /// (Home, «حسابي», the points page, the points store).
  static String get pointsGoToHolder => jovxL10n.familyPointsGoToHolder;

  /// The «النقاط والمكافآت» row of «حسابي» for the family member.
  static String get pointsRowSubtitle => jovxL10n.familyPointsRowSubtitle;

  /// The profile row that deletes the account (the holder's, locked here).
  static String get deleteAccountRow => jovxL10n.familyDeleteAccountRow;

  /// Under the family member's name on his card.
  static String cardUnderFamily(String holderName) => jovxL10n.familyCardUnderFamily(holderName);
  static String get cardUnderFamilyFallback => jovxL10n.familyCardUnderFamilyFallback;

  /// The family member's card tab when the holder's term has ended.
  static String get holderMembershipEnded => jovxL10n.familyHolderMembershipEnded;

  /// The Arabic text for a server failure code.
  static String error(String code) {
    switch (code) {
      case 'AUTH_REQUIRED':
      case 'INVALID_SESSION':
        return jovxL10n.familyError;
      case 'FAMILY_SLOTS_FULL':
        return jovxL10n.familyErrorSeatsFull;
      case 'MEMBERSHIP_EXPIRED':
        return jovxL10n.familyErrorMembershipExpired;
      case 'PHONE_ALREADY_REGISTERED':
        return jovxL10n.familyErrorPhoneRegistered;
      case 'INVALID_PHONE_NUMBER':
        return jovxL10n.familyErrorPhoneInvalid;
      case 'INVALID_REQUEST':
        return fillAll;
      case 'PIN_TOO_WEAK':
        return jovxL10n.familyErrorWeakPin;
      case 'REQUEST_ID_REUSED':
        return jovxL10n.familyErrorRequestFailed;
      case 'BUSY':
        return jovxL10n.familyErrorBusy;
      case 'RATE_LIMITED':
        return jovxL10n.familyErrorTooManyAttempts;
      case 'FAMILY_ACCOUNT_NOT_FOUND':
        return jovxL10n.familyErrorMemberGone;
      case 'NETWORK_TIMEOUT':
        return jovxL10n.errorSlowConnection;
      case 'NETWORK_ERROR':
        return jovxL10n.familyErrorUnreachable;
      default:
        return jovxL10n.familyErrorActionFailed;
    }
  }
}
