import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../home/domain/home_offer.dart';
import '../../member/data/member_repository.dart' show memberImageUrls;
import '../domain/store_catalog.dart';

/// Where the Store's product list comes from.
abstract interface class StoreProductsSource {
  /// One page of the products matching [query], in the server's order,
  /// starting at [offset].
  ///
  /// [seed] (0 to [StoreProductsRepository.maxSeed]) asks for the random order
  /// of the Store's «الكل» tab, for a query in the default order
  /// ([StoreQuery.isRandomListing]); every page of one listing carries the
  /// same one. It is ignored for any other query.
  /// A source that cannot order randomly ignores it too. A server that does
  /// not know the random order makes the call throw [StoreRandomUnsupported].
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0, int? seed});

  /// The categories the list can be narrowed to, in the server's order.
  Future<List<StoreCategory>> categories();
}

/// Marking the Store's products as favourites of the signed-in account.
abstract interface class StoreFavoritesSource {
  /// Marks [productId] as a favourite, or removes the mark. Sending the same
  /// again changes nothing on the server.
  Future<void> setFavorite(String productId, {required bool favorite});
}

/// The server answered 400 to a request for the random order (`sort=RANDOM`
/// with a seed in range): it is an older server that does not know it. Any
/// other failure is not this one.
class StoreRandomUnsupported implements Exception {
  const StoreRandomUnsupported();

  @override
  String toString() => 'StoreRandomUnsupported';
}

/// The Store's products from the Spring API.
///
/// The server ranks the opening list. With a seed it is `sort=RANDOM` (the
/// Store's «الكل» tab: the featured partners' 20 places first, the same all
/// day, then a random order the seed decides); without one it is
/// `sort=RECOMMENDED` (today's featured gold partners first, partners and
/// categories taking turns), which the server keeps the same all day, so the
/// pages follow one another.
///
/// A guest reads the public list. A signed-in member reads the same list from
/// the member's route, where every product says whether the account marked it
/// as a favourite, and which can be narrowed to those.
class StoreProductsRepository
    implements StoreProductsSource, StoreFavoritesSource {
  static const pageSize = 20;


  /// The largest seed the server accepts for `sort=RANDOM`.
  static const maxSeed = 2147483647;

  final spring.JovxApi? _api;

  /// Only this store's products (a partner's page); null lists every store.
  final String? storeId;

  /// Whether a member is signed in now; null reads the public list always.
  final bool Function()? signedIn;

  const StoreProductsRepository({
    spring.JovxApi? api,
    this.storeId,
    this.signedIn,
  }) : _api = api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) => _call(() async {
    // Only a query in the default order «الكل» is a random listing.
    final random = seed != null && query.isRandomListing;
    final spring.PublicProductPage answer;
    try {
      answer = await _page(query, offset, random ? seed : null);
    } on DioException catch (error) {
      // The seed is always in range, so a 400 to a random request means the
      // server does not know the order (an older one), not a bad request.
      if (random && error.response?.statusCode == 400) {
        throw const StoreRandomUnsupported();
      }
      rethrow;
    }
    final items = answer.items ?? const <spring.PublicProductView>[];
    final next = offset + items.length;
    return HomeOfferPage(
      [for (final item in items) ?_product(item)],
      nextOffset: items.isEmpty || next >= (answer.total ?? 0) ? null : next,
      total: answer.total,
    );
  });

  @override
  Future<void> setFavorite(String productId, {required bool favorite}) => _call(
    () => favorite
        ? _client.catalogController.addProductFavourite(productId: productId)
        : _client.catalogController.removeProductFavourite(
            productId: productId,
          ),
  );

  /// A signed-in member reads the member route, whose products say which are
  /// favourites; a guest reads the public one. A member route that answers
  /// with an error falls back to the public one, as the product list does
  /// (the Store still opens, without the hearts). A 404 from the public route
  /// too is an older server without the route.
  Future<spring.PublicProductPage> _page(
    StoreQuery query,
    int offset,
    int? seed,
  ) async {
    final text = query.text.isEmpty ? null : query.text;
    final inStock = query.inStockOnly ? true : null;
    if (query.favoritesOnly || (signedIn?.call() ?? false)) {
      try {
        return await _client.catalogController.memberProducts(
          q: text,
          categoryId: query.categoryId,
          storeId: storeId,
          inStock: inStock,
          favouritesOnly: query.favoritesOnly ? true : null,
          sort: seed != null
              ? spring.MemberProductsSort.random
              : switch (query.order) {
                  StoreOrder.recommended =>
                    spring.MemberProductsSort.recommended,
                  StoreOrder.highestPoints =>
                    spring.MemberProductsSort.pointsDesc,
                  StoreOrder.biggestDiscount =>
                    spring.MemberProductsSort.discountPercentDesc,
                },
          seed: seed,
          offset: offset,
          limit: pageSize,
        );
      } on DioException catch (error) {
        // The server answered, but not with the member's list (an older
        // server, a session that has just ended): the Store still opens,
        // without the hearts. The favourites have no public list to show.
        if (query.favoritesOnly || error.response == null) rethrow;
      }
    }
    return _client.catalogController.publicSearch(
      q: text,
      categoryId: query.categoryId,
      storeId: storeId,
      inStock: inStock,
      sort: seed != null
          ? spring.PublicSearchSort.random
          : switch (query.order) {
              StoreOrder.recommended => spring.PublicSearchSort.recommended,
              StoreOrder.highestPoints => spring.PublicSearchSort.pointsDesc,
              StoreOrder.biggestDiscount =>
                spring.PublicSearchSort.discountPercentDesc,
            },
      seed: seed,
      offset: offset,
      limit: pageSize,
    );
  }

  @override
  Future<List<StoreCategory>> categories() => _call(() async {
    final answer = await _client.catalogController.publicCategories();
    return [
      for (final item in answer)
        if (item.id != null && (item.name ?? '').trim().isNotEmpty)
          StoreCategory(id: item.id!, name: item.name!.trim()),
    ];
  });

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  /// Null for an item without what a card needs.
  static HomeOffer? _product(spring.PublicProductView item) {
    final id = item.id, name = item.name;
    final price = item.priceAmount, memberPrice = item.memberPriceAmount;
    if (id == null || name == null || price == null || memberPrice == null) {
      return null;
    }
    final pictures = memberImageUrls(item.imageUrls);
    return HomeOffer(
      id: id,
      name: name,
      storeId: item.storeId?.trim() ?? '',
      storeName: item.storeName ?? '',
      cityName: item.cityName?.trim() ?? '',
      categoryId: item.categoryId ?? '',
      categoryName: item.categoryName ?? '',
      price: price,
      memberPrice: memberPrice,
      discountPercent: item.discountPercent ?? 0,
      points: item.points ?? 0,
      imageUrl: pictures.firstOrNull ?? '',
      imageUrls: pictures,
      description: item.description?.trim() ?? '',
      outOfStock: item.outOfStock ?? false,
      favorite: item.favourite ?? false,
    );
  }
}
