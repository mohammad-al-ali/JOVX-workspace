import 'jovx_l10n.dart';

/// Words on the shared partner and product cards.
abstract final class JovxCardStrings {
  static String get addFavorite => jovxL10n.cardAddFavorite;
  static String get removeFavorite => jovxL10n.cardRemoveFavorite;
  static String get outOfStock => jovxL10n.cardOutOfStock;
  static String get featured => jovxL10n.cardFeatured;

  static String points(String amount) => jovxL10n.cardPoints(amount);
  static String views(int count) => jovxL10n.cardViews(count);
}
