import '../../store/domain/store_models.dart';

/// Rotate partners daily and prefer different product categories. Discounts
/// rank products within a partner, rather than letting one seller fill home.
List<StoreProduct> diverseProductOffers(
  Iterable<StoreProduct> products, {
  DateTime? now,
  int limit = 3,
}) {
  if (limit <= 0) return [];
  final time = now ?? DateTime.now();
  final eligible =
      products
          .where(
            (p) =>
                p.sellerType == 'partner' &&
                !p.rewardOnly &&
                p.status == 'published' &&
                p.stock > 0 &&
                p.discountPercent > 0 &&
                (p.offerStart == null || !time.isBefore(p.offerStart!)) &&
                (p.offerEnd == null || time.isBefore(p.offerEnd!)),
          )
          .toList()
        ..sort((a, b) {
          final discount = b.discountPercent.compareTo(a.discountPercent);
          return discount != 0 ? discount : a.id.compareTo(b.id);
        });
  String sellerKey(StoreProduct p) => p.sellerId.isNotEmpty
      ? p.sellerId
      : p.partnerId.isNotEmpty
      ? p.partnerId
      : p.seller;
  final groups = <String, List<StoreProduct>>{};
  for (final product in eligible) {
    groups.putIfAbsent(sellerKey(product), () => []).add(product);
  }
  final keys = groups.keys.toList()..sort();
  if (keys.isEmpty) return [];
  final day =
      DateTime.utc(time.year, time.month, time.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  final offset = day % keys.length;
  final rotated = [...keys.skip(offset), ...keys.take(offset)];
  final chosen = <StoreProduct>[];
  final sellers = <String>{};
  final categories = <String>{};
  // First offer a mix of categories, then fill with other distinct partners.
  for (final requireNewCategory in [true, false]) {
    for (final key in rotated) {
      if (chosen.length >= limit) return chosen;
      if (sellers.contains(key)) continue;
      final candidates = groups[key]!.where(
        (p) => !requireNewCategory || !categories.contains(p.category.trim()),
      );
      if (candidates.isEmpty) continue;
      final product = candidates.first;
      chosen.add(product);
      sellers.add(key);
      categories.add(product.category.trim());
    }
  }
  // With fewer partners, show fewer cards instead of repeating one partner.
  return chosen;
}
