import '../../../core/localization/jovx_product_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../home/domain/home_offer.dart';
import 'store_widgets.dart' show storeMoney;

/// «توفّر 100 ل.س وتكسب 80 نقطة» for the sheet and the page of a product. Each
/// part shows only when it is above 0; null when neither does.
String? productBenefitLine(HomeOffer offer) {
  final parts = [
    if (offer.saving > 0) JovxProductStrings.youSave(storeMoney(offer.saving)),
    if (offer.points > 0)
      JovxProductStrings.youEarn(JovxCurrency.formatNumber(offer.points)),
  ];
  return parts.isEmpty ? null : parts.join(' ');
}
