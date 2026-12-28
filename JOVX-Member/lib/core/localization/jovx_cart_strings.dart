import 'jovx_l10n.dart';

/// Texts of the member's cart (Arabic, RTL).
abstract final class JovxCartStrings {
  static String get title => jovxL10n.cartTitle;
  static String get add => jovxL10n.cartAdd;
  static String get adding => jovxL10n.cartAdding;
  static String added(int quantity) => jovxL10n.cartAdded(quantity);
  static String get view => jovxL10n.cartView;

  static String get noticeTitle => jovxL10n.cartNoticeTitle;
  static String get noticeBody =>
      jovxL10n.cartNoticeBody;
  static String get noticeOk => jovxL10n.cartNoticeOk;

  static String get intro => jovxL10n.cartIntro;
  static String get empty => jovxL10n.cartEmpty;
  static String get retry => jovxL10n.commonRetry;
  static String get unavailable => jovxL10n.cartUnavailable;
  static String get outOfStock => jovxL10n.cartOutOfStock;
  static String get remove => jovxL10n.cartRemove;
  static String get increase => jovxL10n.cartIncrease;
  static String get decrease => jovxL10n.cartDecrease;
  static String hoursLeft(int hours) => jovxL10n.cartHoursLeft(hours);
  static String get lessThanHour => jovxL10n.cartLessThanHour;

  static Map<String, String> get errors => <String, String>{
    'PRODUCT_NOT_AVAILABLE': jovxL10n.cartErrorsProductNotAvailable,
    'PRODUCT_NOT_FOUND': jovxL10n.cartErrorsProductNotFound,
    'CART_FULL': jovxL10n.cartErrorsCartFull,
    'AUTH_REQUIRED': jovxL10n.cartErrorsAuthRequired,
    'NETWORK_ERROR': jovxL10n.cartErrorsNetworkError,
  };
  static String get unknownError => jovxL10n.cartUnknownError;
}
