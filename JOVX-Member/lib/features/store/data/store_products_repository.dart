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
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0});

  /// The categories the list can be narrowed to, in the server's order.
  Future<List<StoreCategory>> categories();
}

/// Marking the Store's products as favourites of the signed-in account.
abstract interface class StoreFavoritesSource {
  /// Marks [productId] as a favourite, or removes the mark. Sending the same
  /// again changes nothing on the server.
  Future<void> setFavorite(String productId, {required bool favorite});
}

/// The Store's products from the Spring API.
///
/// The server ranks the opening list (`sort=RECOMMENDED`: today's featured
/// gold partners first, partners and categories taking turns) and keeps it
/// the same all day, so the pages follow one another.
///
/// A guest reads the public list. A signed-in member reads the same list from
/// the member's route, where every product says whether the account marked it
/// as a favourite, and which can be narrowed to those.
class StoreProductsRepository
    implements StoreProductsSource, StoreFavoritesSource {
  static const pageSize = 20;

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
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0}) => _call(
    () async {
      final answer = await _page(query, offset);
      final items = answer.items ?? const <spring.PublicProductView>[];
      final next = offset + items.length;
      return HomeOfferPage(
        [for (final item in items) ?_product(item)],
        nextOffset: items.isEmpty || next >= (answer.total ?? 0) ? null : next,
        total: answer.total,
      );
    },
  );

  @override
  Future<void> setFavorite(String productId, {required bool favorite}) => _call(
    () => favorite
        ? _client.catalogController.addProductFavourite(productId: productId)
        : _client.catalogController.removeProductFavourite(
            productId: productId,
          ),
  );

  Future<spring.PublicProductPage> _page(StoreQuery query, int offset) async {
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
          sort: switch (query.order) {
            StoreOrder.recommended => spring.MemberProductsSort.recommended,
            StoreOrder.biggestDiscount =>
              spring.MemberProductsSort.discountPercentDesc,
            StoreOrder.lowestPrice => spring.MemberProductsSort.priceAsc,
            StoreOrder.name => spring.MemberProductsSort.name2,
          },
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
      sort: switch (query.order) {
        StoreOrder.recommended => spring.PublicSearchSort.recommended,
        StoreOrder.biggestDiscount =>
          spring.PublicSearchSort.discountPercentDesc,
        StoreOrder.lowestPrice => spring.PublicSearchSort.priceAsc,
        StoreOrder.name => spring.PublicSearchSort.name2,
      },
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
