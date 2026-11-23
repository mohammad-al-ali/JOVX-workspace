import '../../store/domain/store_syp_amount.dart';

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
    if (list == null || list <= 0) return 'أدخل السعر كاملًا؛ مثال: 360 ألف = 360000.';
    final member = inherit ? inherited(list, bps) : StoreSypAmount.parseInput(memberText);
    if (member == null) return 'السعر للزبون: ${StoreSypAmount.formatWithUnit(list)}';
    return 'سعر العضو: ${StoreSypAmount.formatWithUnit(member)} • التوفير: ${StoreSypAmount.formatWithUnit(list - member)}';
  }
}
