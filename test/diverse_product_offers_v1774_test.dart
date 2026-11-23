import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/presentation/diverse_product_offers.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_models.dart';

StoreProduct product(String id, String seller, String category,
    {int memberPrice = 90, int stock = 5, String? end}) =>
    StoreProduct.fromJson({
      'id': id, 'sellerId': seller, 'sellerType': 'partner',
      'category': category, 'price': 100, 'memberPrice': memberPrice,
      'stock': stock, 'status': 'published', 'offerEnd': end,
    });

void main() {
  final now = DateTime.utc(2026, 10, 27, 12);
  test('one high-discount seller cannot occupy every card', () {
    final result = diverseProductOffers([
      product('g1', 'gym', 'fitness', memberPrice: 20),
      product('g2', 'gym', 'fitness', memberPrice: 25),
      product('g3', 'gym', 'fitness', memberPrice: 30),
      product('f1', 'food', 'food'), product('p1', 'phones', 'phones'),
    ], now: now);
    expect(result.length, 3);
    expect(result.map((p) => p.sellerId).toSet().length, 3);
  });
  test('excludes empty stock and expired offers', () {
    final result = diverseProductOffers([
      product('empty', 'a', 'food', stock: 0),
      product('expired', 'b', 'food', end: '2026-10-26T00:00:00Z'),
      product('live', 'c', 'food'),
    ], now: now);
    expect(result.map((p) => p.id), ['live']);
  });
  test('rotates partners across days, stable during the same day', () {
    final items = List.generate(8, (i) => product('$i', 'seller$i', 'same'));
    final today = diverseProductOffers(items, now: now).map((p) => p.id).toList();
    expect(diverseProductOffers(items.reversed, now: now)
        .map((p) => p.id).toList(), today);
    expect(diverseProductOffers(items, now: now.add(const Duration(days: 1)))
        .map((p) => p.id).toList(), isNot(today));
  });
  test('prioritizes category variety and does not invent repeated offers', () {
    final items = [product('a', 'a', 'food'), product('b', 'b', 'food'),
      product('c', 'c', 'phones'), product('d', 'd', 'flowers')];
    expect(diverseProductOffers(items, now: now)
        .map((p) => p.category).toSet().length, 3);
    expect(diverseProductOffers([items.first, items.first], now: now).length, 1);
  });
}
