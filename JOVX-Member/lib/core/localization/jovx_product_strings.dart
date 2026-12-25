/// Words of a partner's product: its details sheet and its page «احصل عليه»
/// (Arabic, RTL).
abstract final class JovxProductStrings {
  // The sheet's two buttons.
  static const getIt = 'احصل عليه';
  static const showStore = 'عرض المتجر';

  /// «توفّر 100 ل.س»; [amount] is the money text.
  static String youSave(String amount) => 'توفّر $amount';

  /// «وتكسب 80 نقطة»; [points] is the formatted number.
  static String youEarn(String points) => 'وتكسب $points نقطة';

  /// The snack when «عرض المتجر» opened nothing: the store was not found, or
  /// the network failed.
  static const storeOpenFailed =
      'تعذر فتح صفحة المتجر. تحقق من الاتصال ثم أعد المحاولة.';

  // The product's page.
  static const pageTitle = 'تفاصيل المنتج';
  static const outOfStock = 'غير متوفر حالياً';

  /// Reads «صورة 2 من 3» for a picture of the product.
  static String pictureOf(int position, int total) =>
      'صورة $position من $total';

  /// The title over the product's own words.
  static const about = 'عن المنتج';

  // The place section.
  static const whereToGetIt = 'أين تحصل عليه';
  static const placeLoading = 'نحمّل عنوان المتجر';
  static const placeNoAddress = 'عنوان المتجر غير مضاف بعد.';
  static const placeFailedTitle = 'تعذر تحميل عنوان المتجر';
  static const placeFailedMessage = 'تحقق من الاتصال ثم أعد المحاولة.';
  static const launchFailed = 'تعذر فتح الرابط على هذا الجهاز.';
}
