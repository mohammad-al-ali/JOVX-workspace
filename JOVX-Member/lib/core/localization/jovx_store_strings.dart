import 'jovx_l10n.dart';

/// Words of the Store page: its list states and its filter sheet.
abstract final class JovxStoreStrings {
  static String get allCategories => jovxL10n.commonAll;
  static String get searchResults => jovxL10n.storeSearchResults;
  static String get partnerProducts => jovxL10n.storePartnerProducts;

  static String get pointsStoreTitle => jovxL10n.storePointsStoreTitle;
  static String get pointsStoreBody => jovxL10n.storePointsStoreBody;

  static String get loadFailedTitle => jovxL10n.storeLoadFailedTitle;
  static String get loadFailedBody => jovxL10n.storeLoadFailedBody;
  static String get retry => jovxL10n.commonRetry;
  static String get moreFailed => jovxL10n.storeMoreFailed;

  static String get myFavorites => jovxL10n.storeMyFavorites;
  static String get favoriteAdded => jovxL10n.storeFavoriteAdded;
  static String get favoriteRemoved => jovxL10n.storeFavoriteRemoved;
  static String get favoriteFailed => jovxL10n.storeFavoriteFailed;
  static String get favoriteProductGone => jovxL10n.storeFavoriteProductGone;
  static String get favoritesEmptyTitle => jovxL10n.storeFavoritesEmptyTitle;
  static String get favoritesEmptyBody => jovxL10n.storeFavoritesEmptyBody;
  static String get showAllProducts => jovxL10n.storeShowAllProducts;

  static String get loginRequiredTitle => jovxL10n.storeLoginRequiredTitle;
  static String get loginRequiredBody => jovxL10n.storeLoginRequiredBody;
  static String get loginAction => jovxL10n.storeLoginAction;

  static String get noResultsTitle => jovxL10n.storeNoResultsTitle;
  static String get noResultsBody => jovxL10n.storeNoResultsBody;
  static String get clearSearchAndFilters => jovxL10n.storeClearSearchAndFilters;

  static String get emptyTitle => jovxL10n.storeEmptyTitle;
  static String get emptyBody =>
      jovxL10n.storeEmptyBody;
  static String get emptyNote => jovxL10n.storeEmptyNote;

  static String get filterTitle => jovxL10n.storeFilterTitle;
  static String get orderTitle => jovxL10n.storeOrderTitle;
  static String get orderAll => jovxL10n.commonAll;
  static String get orderHighestPoints => jovxL10n.storeOrderHighestPoints;
  static String get orderBiggestDiscount => jovxL10n.storeOrderBiggestDiscount;
  static String get clearAll => jovxL10n.storeClearAll;
  static String get showResults => jovxL10n.storeShowResults;
}
