import '../../store/domain/store_syp_amount.dart';
import '../../../core/localization/jovx_l10n.dart';

class PartnerProductPricing {
  static int? inherited(int list, int basisPoints) => basisPoints == 0
      ? null
      : (list * (10000 - basisPoints) + 5000) ~/ 10000;

  static String normalizeDigits(String input) {
    var output = input;
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    for (var i = 0; i < 10; i++) {
      output = output.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
    }
    return output;
  }

  static int? integer(String input) => int.tryParse(normalizeDigits(input).trim());

  static String preview(String listText, String memberText, bool inherit, int bps) {
    final list = StoreSypAmount.parseInput(listText);
    if (list == null || list <= 0) return jovxL10n.partnerPriceEnterFull;
    final member = inherit ? inherited(list, bps) : StoreSypAmount.parseInput(memberText);
    if (member == null) return jovxL10n.partnerPriceCustomer(StoreSypAmount.formatWithUnit(list));
    return jovxL10n.partnerPriceMemberAndSaving(StoreSypAmount.formatWithUnit(member), StoreSypAmount.formatWithUnit(list - member));
  }
}
