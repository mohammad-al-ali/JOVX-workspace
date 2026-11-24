import '../../core/utils/admin_utils.dart';

String storeMoney(dynamic value) => '${storeMoneyNumber(value)} ل.س';

String storeMoneyNumber(dynamic value) {
  final amount = i(value);
  final negative = amount < 0;
  final raw = amount.abs().toString();
  final grouped = StringBuffer();
  for (var index = 0; index < raw.length; index++) {
    if (index > 0 && (raw.length - index) % 3 == 0) grouped.write(',');
    grouped.write(raw[index]);
  }
  return '${negative ? '-' : ''}$grouped';
}

String storeMoneyInput(dynamic value) => i(value).toString();

int? parseStoreMoney(String raw) {
  var normalized = raw.trim();
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  for (var index = 0; index < 10; index++) {
    normalized = normalized
        .replaceAll(arabic[index], '$index')
        .replaceAll(persian[index], '$index');
  }
  normalized = normalized.replaceAll(RegExp(r'[\s,_٬،]'), '');
  if (!RegExp(r'^\d+$').hasMatch(normalized)) return null;
  return int.tryParse(normalized);
}

int? storeSaving(dynamic listPrice, dynamic memberPrice) {
  if (memberPrice == null) return null;
  final saving = i(listPrice) - i(memberPrice);
  return saving < 0 ? 0 : saving;
}

String storeImageUrl(Map<String, dynamic> product) {
  final urls = storeImageUrls(product);
  return urls.isEmpty ? '' : urls.first;
}

List<String> storeImageUrls(Map<String, dynamic> product) {
  final images = List<Map<String, dynamic>>.of(mapList(product['images']))
    ..sort((left, right) {
      final leftPrimary =
          b(left['primary']) || b(left['is_primary']);
      final rightPrimary =
          b(right['primary']) || b(right['is_primary']);
      if (leftPrimary != rightPrimary) return leftPrimary ? -1 : 1;
      return i(left['sort'] ?? left['sort_order'])
          .compareTo(i(right['sort'] ?? right['sort_order']));
    });
  final candidates = <Object?>[
    product['primaryThumb'],
    product['primary_thumb'],
    product['primaryImage'],
    product['primary_image'],
    product['imageUrl'],
    product['image_url'],
    for (final image in images) ...[
      image['thumbUrl'], image['thumb_url'], image['url'], image['image_url'],
    ],
  ];
  return candidates.map((value) => value?.toString().trim() ?? '')
      .where((url) => url.isNotEmpty).toSet().toList();
}
