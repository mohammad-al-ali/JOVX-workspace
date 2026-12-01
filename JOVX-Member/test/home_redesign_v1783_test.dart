import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_redesign_widgets.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_product_rankings.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_models.dart';

StoreProduct product(
  String id, {
  int price = 100,
  int memberPrice = 80,
  int views = 1,
  String status = 'published',
  String? end,
}) => StoreProduct.fromJson({
  'id': id,
  'sellerType': 'partner',
  'price': price,
  'memberPrice': memberPrice,
  'view_count': views,
  'stock': 5,
  'status': status,
  'offerEnd': end,
});
void main() {
  test('most viewed leaves out unpublished and expired products', () {
    final now = DateTime.utc(2026, 11, 9);
    final items = [
      product('shown'),
      product('hidden', status: 'pending'),
      product('expired', end: '2026-11-08T00:00:00Z'),
    ];
    expect(
      homeMostViewed(items, views: (p) => 5, now: now).map((p) => p.id),
      ['shown'],
    );
  });
  test(
    'view ranking uses live acknowledged count, excludes zero, deduplicates',
    () {
      final a = product('a'), b = product('b'), z = product('z');
      final counts = {'a': 50, 'b': 100, 'z': 0};
      expect(
        homeMostViewed([a, a, z, b], views: (p) => counts[p.id]!).map((p) => p.id),
        ['b', 'a'],
      );
    },
  );
  test('daily message changes at Syria midnight, stable through the day', () {
    expect(
      homeDailyMessage(DateTime.utc(2026, 11, 9, 20, 59)),
      isNot(homeDailyMessage(DateTime.utc(2026, 11, 9, 21))),
    );
    expect(
      homeDailyMessage(DateTime.utc(2026, 11, 9, 21)),
      homeDailyMessage(DateTime.utc(2026, 11, 10, 16)),
    );
  });
}
