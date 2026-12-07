import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../home/domain/home_offer.dart';
import '../data/store_products_repository.dart';
import '../domain/store_catalog.dart';

/// The Store's product list, a page at a time. The server searches, filters
/// and orders; this only keeps what arrived and asks for the next page.
class StoreProductsController extends ChangeNotifier {
  final StoreProductsSource source;
  StoreProductsController({this.source = const StoreProductsRepository()});

  /// The products shown so far, in the server's order.
  List<HomeOffer> products = const [];
  List<StoreCategory> categories = const [];
  StoreQuery query = const StoreQuery();

  /// A page is on its way.
  bool loading = false;

  /// The last page asked for did not arrive; [loadMore] asks again.
  bool failed = false;

  /// How many products the query has in all; null until the server said.
  int? total;

  int? _next = 0;
  bool _opened = false;
  bool _disposed = false;

  /// Answers for an earlier query or refresh are dropped.
  int _generation = 0;
  final _shown = <String>{};

  /// Whether the server has products after the ones shown.
  bool get hasMore => _next != null;

  /// The first page has not arrived yet.
  bool get waitingForFirstPage => products.isEmpty && loading;

  /// The first visit loads the categories and the first page; later visits
  /// keep the list as the member left it.
  Future<void> open() async {
    if (_opened) return;
    _opened = true;
    unawaited(_loadCategories());
    await loadMore();
  }

  /// Starts the list again from the first page, for the same query.
  Future<void> refresh() {
    _opened = true;
    unawaited(_loadCategories());
    return _restart();
  }

  /// Shows another search, category, filter or order from its first page.
  Future<void> show(StoreQuery next) {
    if (next == query) return Future.value();
    query = next;
    return _restart();
  }

  Future<void> _restart() {
    _generation++;
    products = const [];
    total = null;
    _shown.clear();
    _next = 0;
    loading = false;
    failed = false;
    return loadMore();
  }

  /// Asks for the next page; does nothing while one is on its way or when the
  /// list has ended.
  Future<void> loadMore() async {
    final offset = _next;
    if (loading || offset == null) return;
    final generation = _generation;
    loading = true;
    failed = false;
    _notify();
    try {
      final page = await source.products(query, offset: offset);
      if (generation != _generation) return;
      // The day's order can move once while the member scrolls (a product
      // added or sold out): a product already shown is not shown twice.
      products = [
        ...products,
        for (final product in page.offers)
          if (_shown.add(product.id)) product,
      ];
      _next = page.nextOffset;
      total = page.total;
    } catch (_) {
      if (generation != _generation) return;
      failed = true;
    } finally {
      if (generation == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  /// The chips are a convenience: without them the list still works, and the
  /// next refresh asks again.
  Future<void> _loadCategories() async {
    try {
      final loaded = await source.categories();
      if (_disposed) return;
      categories = loaded;
      _notify();
    } catch (_) {}
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
