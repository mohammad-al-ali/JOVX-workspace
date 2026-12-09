import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../home/domain/home_offer.dart';
import '../data/store_products_repository.dart';
import '../domain/store_catalog.dart';

/// The Store's product list, a page at a time. The server searches, filters
/// and orders; this only keeps what arrived and asks for the next page.
///
/// The server also keeps each account's favourites; this shows what the pages
/// said and turns a heart while its change is on the way.
class StoreProductsController extends ChangeNotifier {
  final StoreProductsSource source;

  /// Where a favourite is marked; null when this list has no hearts.
  final StoreFavoritesSource? favoritesSource;

  StoreProductsController({
    this.source = const StoreProductsRepository(),
    StoreFavoritesSource? favorites,
  }) : favoritesSource = favorites ?? _favoritesOf(source);

  /// The list's own source marks the favourites when it can.
  static StoreFavoritesSource? _favoritesOf(Object source) =>
      source is StoreFavoritesSource ? source : null;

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
  final _favorites = <String>{};

  /// Products whose heart was tapped and the server has not answered yet.
  final _savingFavorites = <String>{};

  /// Whether the signed-in account marked the product as a favourite.
  bool isFavorite(String productId) => _favorites.contains(productId);

  /// Turns the product's heart and tells the server; answers the new state.
  ///
  /// The heart turns at once and turns back when the server refuses; the
  /// error is thrown on for the screen to explain. Null when nothing was
  /// sent: an earlier tap on the same product is still on its way.
  Future<bool?> toggleFavorite(String productId) async {
    final target = favoritesSource;
    if (target == null || !_savingFavorites.add(productId)) return null;
    final favorite = !_favorites.contains(productId);
    _mark(productId, favorite);
    _notify();
    try {
      await target.setFavorite(productId, favorite: favorite);
      if (!favorite && query.favoritesOnly) _leaveFavoritesList(productId);
      return favorite;
    } catch (_) {
      _mark(productId, !favorite);
      rethrow;
    } finally {
      _savingFavorites.remove(productId);
      _notify();
    }
  }

  void _mark(String productId, bool favorite) =>
      favorite ? _favorites.add(productId) : _favorites.remove(productId);

  /// A product that stopped being a favourite leaves the favourites list.
  void _leaveFavoritesList(String productId) {
    final kept = [
      for (final product in products)
        if (product.id != productId) product,
    ];
    if (kept.length == products.length) return;
    products = kept;
    // The server's list is one shorter now, so its next page starts one
    // earlier.
    final next = _next, count = total;
    if (next != null && next > 0) _next = next - 1;
    if (count != null && count > 0) total = count - 1;
  }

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
    // The new pages say again which products are favourites.
    _favorites.removeWhere((id) => !_savingFavorites.contains(id));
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
      for (final product in page.offers) {
        // A heart that is being changed keeps what the member chose.
        if (!_savingFavorites.contains(product.id)) {
          _mark(product.id, product.favorite);
        }
      }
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
