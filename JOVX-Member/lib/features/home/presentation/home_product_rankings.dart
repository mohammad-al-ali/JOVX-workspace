import '../../store/domain/store_models.dart';

List<StoreProduct> homeRankedProducts(
  Iterable<StoreProduct> products, {
  required bool byViews,
  required int Function(StoreProduct) views,
  DateTime? now,
  int limit = 4,
}) {
  final time = now ?? DateTime.now();
  final seen = <String>{};
  final rows = products
      .where(
        (p) =>
            p.sellerType == 'partner' &&
            !p.rewardOnly &&
            p.status == 'published' &&
            p.stock > 0 &&
            (p.offerStart == null || !time.isBefore(p.offerStart!)) &&
            (p.offerEnd == null || time.isBefore(p.offerEnd!)) &&
            (byViews ? views(p) > 0 : p.discountPercent > 0) &&
            seen.add(p.id),
      )
      .toList();
  rows.sort((a, b) {
    final score = byViews
        ? views(b).compareTo(views(a))
        : b.discountPercent.compareTo(a.discountPercent);
    return score != 0 ? score : a.id.compareTo(b.id);
  });
  return rows.take(limit < 0 ? 0 : limit).toList(growable: false);
}
