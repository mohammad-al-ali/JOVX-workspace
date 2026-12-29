import 'jovx_l10n.dart';

/// Words of a partner's product: its details sheet and its page «احصل عليه»
/// (Arabic, RTL).
abstract final class JovxProductStrings {
  // The sheet's two buttons.
  static String get getIt => jovxL10n.productGetIt;
  static String get showStore => jovxL10n.productShowStore;

  /// «توفّر 100 ل.س»; [amount] is the money text.
  static String youSave(String amount) => jovxL10n.productYouSave(amount);

  /// «وتكسب 80 نقطة»; [points] is the formatted number.
  static String youEarn(String points) => jovxL10n.productYouEarn(points);

  /// The snack when «عرض المتجر» opened nothing: the store was not found, or
  /// the network failed.
  static String get storeOpenFailed =>
      jovxL10n.productStoreOpenFailed;

  // The product's page.
  static String get pageTitle => jovxL10n.productPageTitle;
  static String get outOfStock => jovxL10n.productOutOfStock;

  /// Reads «صورة 2 من 3» for a picture of the product.
  static String pictureOf(int position, int total) =>
      jovxL10n.productPictureOf(position, total);

  /// The title over the product's own words.
  static String get about => jovxL10n.productAbout;

  // The place section.
  static String get whereToGetIt => jovxL10n.productWhereToGetIt;
  static String get placeLoading => jovxL10n.productPlaceLoading;
  static String get placeNoAddress => jovxL10n.productPlaceNoAddress;
  static String get placeFailedTitle => jovxL10n.productPlaceFailedTitle;
  static String get placeFailedMessage => jovxL10n.productPlaceFailedMessage;
  static String get launchFailed => jovxL10n.productLaunchFailed;
}
