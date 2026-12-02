import '../../store/domain/store_models.dart';

/// Published partner products with the most views, within their offer window.
/// Discounts are ranked by the server, not here.
List<StoreProduct> homeMostViewed(
  Iterable<StoreProduct> products, {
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
            views(p) > 0 &&
            seen.add(p.id),
      )
      .toList();
  rows.sort((a, b) {
    final score = views(b).compareTo(views(a));
    return score != 0 ? score : a.id.compareTo(b.id);
  });
  return rows.take(limit < 0 ? 0 : limit).toList(growable: false);
}
