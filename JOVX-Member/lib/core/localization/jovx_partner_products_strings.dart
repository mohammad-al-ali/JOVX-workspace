/// Words of the products tab on a partner's page. The list states it shares
/// with the Store are in `JovxStoreStrings`.
abstract final class JovxPartnerProductsStrings {
  static String storeOf(String partner) => 'متجر $partner';

  static String count(int products) =>
      '$products ${products == 1 ? 'منتج' : 'منتجات'} متاحة';

  static const loadFailedTitle = 'تعذر تحميل منتجات الشريك';
  static const noResultsBody =
      'غيّر البحث أو الترتيب وشوف باقي منتجات الشريك.';
}
