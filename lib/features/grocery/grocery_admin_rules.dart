import '../../core/utils/admin_numbers.dart';
bool isValidGroceryPricing({
  required int? listPriceSyp,
  int? memberPriceSyp,
  int? costPriceSyp,
}) {
  if (listPriceSyp == null || listPriceSyp <= 0) return false;
  if (memberPriceSyp != null &&
      (memberPriceSyp < 0 || memberPriceSyp > listPriceSyp)) {
    return false;
  }
  if (costPriceSyp != null && costPriceSyp < 0) return false;
  return true;
}

bool productCanBeActivated(Map<String, dynamic> product) {
  final value = num.tryParse('${product['list_price_syp'] ?? ''}');
  return value != null && value > 0;
}

/// Unit products require whole units; weights may contain decimals.
double? parseGroceryPickedQuantity(String raw, {required bool weighted}) {
  final value = parseAdminDecimal(raw);
  if (value == null || value <= 0 || (!weighted && value != value.truncateToDouble())) return null;
  return value;
}
