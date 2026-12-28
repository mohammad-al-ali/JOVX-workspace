import 'jovx_l10n.dart';

/// Texts of the partners page: chips, filters, sort, results line and cards
/// (Arabic, RTL). The search box texts are in `JovxPartnerSearchStrings`.
abstract final class JovxPartnersPageStrings {
  // Chips.
  static String get all => jovxL10n.commonAll;
  static String get featured => jovxL10n.partnersPageFeatured;

  // Headings between the tiers in the list.
  static String get tierSectionGold => jovxL10n.partnersPageTierSectionGold;
  static String get tierSectionSilver => jovxL10n.partnersPageTierSectionSilver;
  static String get tierSectionBronze => jovxL10n.partnersPageTierSectionBronze;
  static String get tierSectionOthers => jovxL10n.partnersPageTierSectionOthers;
  static String get tierSectionExpanded => jovxL10n.partnersPageTierSectionExpanded;
  static String get tierSectionCollapsed => jovxL10n.partnersPageTierSectionCollapsed;
  static String get tierSectionCollapseHint => jovxL10n.partnersPageTierSectionCollapseHint;
  static String get tierSectionExpandHint => jovxL10n.partnersPageTierSectionExpandHint;

  // The heart beside the search box.
  static String get favoritesOnly => jovxL10n.partnersPageFavoritesOnly;

  // Sort.
  static String get sortTitle => jovxL10n.partnersPageSortTitle;
  static String get sortAll => jovxL10n.commonAll;
  static String get sortNearest => jovxL10n.partnersPageSortNearest;
  static String get sortDiscount => jovxL10n.partnersPageSortDiscount;
  static String get locating => jovxL10n.partnersPageLocating;

  // Results line.
  static String get map => jovxL10n.partnersPageMap;
  static String get mapTitle => jovxL10n.partnersPageMapTitle;
  static String get mapEmpty => jovxL10n.partnersPageMapEmpty;
  static String get mapLoading => jovxL10n.partnersPageMapLoading;
  static String get mapFailedTitle => jovxL10n.partnersPageMapFailedTitle;
  static String get mapOpenPartner => jovxL10n.partnersPageMapOpenPartner;
  static String get mapYourLocation => jovxL10n.partnersPageMapYourLocation;
  static const mapAttribution = '© OpenStreetMap contributors';
  static String mapTruncated(int shown) =>
      jovxL10n.partnersPageMapTruncated(shown);

  /// The button of a partner's and a product's page that opens the map.
  static String get showOnMap => jovxL10n.partnersPageShowOnMap;

  static String partnersCount(int count) => switch (count) {
    0 => jovxL10n.partnersPagePartnersCount0,
    1 => jovxL10n.partnersPagePartnersCount1,
    2 => jovxL10n.partnersPagePartnersCount2,
    <= 10 => jovxL10n.partnersPagePartnersCount10(count),
    _ => jovxL10n.partnersPagePartnersCountOther(count),
  };

  // Cards.
  static String get distanceUnknown => jovxL10n.partnersPageDistanceUnknown;

  /// The capsule on a card that knows the distance: «يبعد 1.2 كم». [distance]
  /// is the text of `partnerDistanceText` («850 م», «1.2 كم»).
  static String distanceAway(String distance) => jovxL10n.partnersPageDistanceAway(distance);
  static String get addFavorite => jovxL10n.partnersPageAddFavorite;
  static String get removeFavorite => jovxL10n.partnersPageRemoveFavorite;

  /// Tooltip of the heart on a partner page's cover.
  static String get coverAddFavorite => jovxL10n.partnersPageCoverAddFavorite;
  static String get signInForFavorites => jovxL10n.partnersPageSignInForFavorites;
  static String get favoriteFailed => jovxL10n.partnersPageFavoriteFailed;
  static String get favoritePartnerGone => jovxL10n.partnersPageFavoritePartnerGone;

  // States.
  static String get loadFailedTitle => jovxL10n.partnersPageLoadFailedTitle;
  static String get loadFailedMessage => jovxL10n.partnersPageLoadFailedMessage;
  static String get moreFailed => jovxL10n.partnersPageMoreFailed;
  static String get retry => jovxL10n.commonRetry;
  static String get emptyTitle => jovxL10n.partnersPageEmptyTitle;
  static String get emptySubtitle => jovxL10n.partnersPageEmptySubtitle;
  static String get favoritesEmptyTitle => jovxL10n.partnersPageFavoritesEmptyTitle;
  static String get favoritesEmptySubtitle => jovxL10n.partnersPageFavoritesEmptySubtitle;

  /// A member's page shown to a partner as a preview: the buttons do nothing.
  static String get previewOnly => jovxL10n.partnersPagePreviewOnly;

  /// A member on a partner's «المتجر» tab, when no product is shown yet.
  static String get noProductsTitle => jovxL10n.partnersPageNoProductsTitle;
  static String get noProductsSubtitle => jovxL10n.partnersPageNoProductsSubtitle;

  /// The partner on its own page, when no product is shown to members yet.
  static String get ownerNoProductsTitle => jovxL10n.partnersPageOwnerNoProductsTitle;
  static String get ownerNoProductsSubtitle =>
      jovxL10n.partnersPageOwnerNoProductsSubtitle;
}

/// Texts of Home's nearby partners card (Arabic, RTL).
abstract final class JovxNearbyPartnersStrings {
  static String get title => jovxL10n.nearbyPartnersTitle;
  static String get seeAll => jovxL10n.nearbyPartnersSeeAll;
  static String get prompt => jovxL10n.nearbyPartnersPrompt;
  static String get hint => jovxL10n.nearbyPartnersHint;
  static String get enable => jovxL10n.nearbyPartnersEnable;
  static String get locating => jovxL10n.nearbyPartnersLocating;
}
