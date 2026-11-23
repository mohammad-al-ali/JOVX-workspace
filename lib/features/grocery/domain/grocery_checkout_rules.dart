bool hasPositiveCatalogPrice(Map<dynamic, dynamic> row) {
  return (num.tryParse('${row['list_price_syp'] ?? ''}') ?? 0) > 0;
}

bool isValidDeliveryPhone(String value) {
  final phone = value.trim();
  if (!RegExp(r'^[0-9+() \-]{6,24}$').hasMatch(phone)) return false;
  return phone.replaceAll(RegExp(r'[^0-9]'), '').length >= 6;
}

List<String> canonicalDeliveryCities(Iterable<Map<String, dynamic>> options) {
  final values = options
      .map((x) => '${x['city'] ?? ''}'.trim())
      .where((x) => x.isNotEmpty)
      .toSet()
      .toList();
  values.sort();
  return values;
}

List<String> canonicalDeliveryAreas(
  Iterable<Map<String, dynamic>> options,
  String city,
) {
  final target = city.trim().toLowerCase();
  final values = options
      .where((x) => '${x['city'] ?? ''}'.trim().toLowerCase() == target)
      .map((x) => '${x['area'] ?? ''}'.trim())
      .where((x) => x.isNotEmpty)
      .toSet()
      .toList();
  values.sort();
  return values;
}
