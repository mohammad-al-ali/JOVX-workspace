import 'jovx_l10n.dart';

/// Texts of the partner area's home, tabs and account page (Arabic, RTL).
abstract final class JovxPartnerHomeStrings {
  // Bottom bar
  static String get tabHome => jovxL10n.partnerHomeTabHome;
  static String get tabProducts => jovxL10n.partnerHomeTabProducts;
  static String get tabSell => jovxL10n.partnerHomeTabSell;
  static String get tabWallet => jovxL10n.partnerHomeTabWallet;
  static String get tabStats => jovxL10n.partnerHomeTabStats;
  static String get tabStore => jovxL10n.partnerHomeTabStore;
  static String get sellSoon => jovxL10n.partnerHomeSellSoon;
  static String get sectionSoon => jovxL10n.partnerHomeSectionSoon;

  // Wallet card
  static String get walletLabel => jovxL10n.partnerHomeWalletLabel;
  static String get walletLow => jovxL10n.partnerHomeWalletLow;

  // Sales
  static String get salesTitle => jovxL10n.partnerHomeSalesTitle;
  static String get today => jovxL10n.partnerHomeToday;
  static String get sevenDays => jovxL10n.partnerHomeSevenDays;
  static String get thirtyDays => jovxL10n.partnerHomeThirtyDays;
  static String get net => jovxL10n.partnerHomeNet;
  static String get points => jovxL10n.partnerHomePoints;
  static String get discount => jovxL10n.partnerHomeDiscount;
  static String get gross => jovxL10n.partnerHomeGross;
  static String get currencyUnit => jovxL10n.commonCurrencySyp;

  // Dashboard
  static String netOf(String period) => '$net · $period';
  static String beforeDiscount(String amount) => '$gross $amount';
  static String get salesUnit => jovxL10n.partnerHomeSalesUnit;
  static String get customersUnit => jovxL10n.partnerHomeCustomersUnit;
  static String get pointsGiven => jovxL10n.partnerHomePointsGiven;
  static String get membersSaved => jovxL10n.partnerHomeMembersSaved;
  static String get dailyTitle => jovxL10n.partnerHomeDailyTitle;
  static String dayFigures(String day, String amount, String sales) => jovxL10n.partnerHomeDayFigures(day, amount, sales);
  static String get topProductsTitle => jovxL10n.partnerHomeTopProductsTitle;
  static String get salesListTitle => jovxL10n.partnerHomeSalesListTitle;
  static String get salesFilterTitle => jovxL10n.partnerHomeSalesFilterTitle;
  static String get filterAll => jovxL10n.commonAll;
  static String get yesterday => jovxL10n.partnerHomeYesterday;
  static String get noMatch => jovxL10n.partnerHomeNoMatch;

  // Sale lines
  static String pieces(String count) => jovxL10n.partnerHomePieces(count);

  // Recent sales
  static String get recentEmpty => jovxL10n.partnerHomeRecentEmpty;
  static String get cancelled => jovxL10n.partnerHomeCancelled;

  // Statistics page
  static String get statsTitle => jovxL10n.partnerHomeStatsTitle;
  static String get contactPhoneEntry => jovxL10n.partnerHomeContactPhoneEntry;
  static String get contactPhoneEntrySubtitle => jovxL10n.partnerHomeContactPhoneEntrySubtitle;
  static String get ratingsEntry => jovxL10n.partnerHomeRatingsEntry;
  static String get ratingsEntrySubtitle => jovxL10n.partnerHomeRatingsEntrySubtitle;
  static String get statsEntrySubtitle => jovxL10n.partnerHomeStatsEntrySubtitle;
  static String get saleDetails => jovxL10n.partnerHomeSaleDetails;
  static String get member => jovxL10n.partnerHomeMember;
  static String get memberNumber => jovxL10n.partnerHomeMemberNumber;
  static String get seller => jovxL10n.partnerHomeSeller;
  static String get store => jovxL10n.partnerHomeStore;
  static String get date => jovxL10n.partnerHomeDate;
  static String get items => jovxL10n.partnerHomeItems;
  static String get noLines => jovxL10n.partnerHomeNoLines;
  static String get status => jovxL10n.partnerHomeStatus;
  static String get statusDone => jovxL10n.partnerHomeStatusDone;
  static String discountPercent(String value) => jovxL10n.partnerHomeDiscountPercent(value);
  static String get close => jovxL10n.commonClose;

  // Errors
  static String get loadFailed => jovxL10n.partnerHomeLoadFailed;
  static String get network => jovxL10n.partnerHomeNetwork;
  static String get forbidden => jovxL10n.partnerHomeForbidden;
  static String get sessionEnded => jovxL10n.partnerHomeSessionEnded;

  // Account page
  static String get pinEntry => jovxL10n.securityChangePinTitle;
  static String get pinEntrySubtitle => jovxL10n.partnerHomePinEntrySubtitle;
  static String get supportEntry => jovxL10n.commonCustomerService;
  static String get supportEntrySubtitle => jovxL10n.partnerHomeSupportEntrySubtitle;
  static String get accountTitle => jovxL10n.partnerHomeAccountTitle;
  static String get roleOwner => jovxL10n.partnerHomeRoleOwner;
  static String get roleEmployee => jovxL10n.partnerHomeRoleEmployee;
  static String get signOut => jovxL10n.partnerHomeSignOut;
  static String get signOutFailed => jovxL10n.partnerHomeSignOutFailed;
  static String get defaultStore => jovxL10n.partnerHomeDefaultStore;
}
