import 'jovx_l10n.dart';

/// Words of the products tab on a partner's page. The list states it shares
/// with the Store are in `JovxStoreStrings`.
abstract final class JovxPartnerProductsStrings {
  static String storeOf(String partner) => jovxL10n.partnerProductsStoreOf(partner);

  static String count(int products) =>
      jovxL10n.partnerProductsAvailableCount(products, products == 1 ? jovxL10n.partnerProductsCount : jovxL10n.partnerProductsCountMany);

  static String get loadFailedTitle => jovxL10n.partnerProductsLoadFailedTitle;
  static String get noResultsBody =>
      jovxL10n.partnerProductsNoResultsBody;
}
