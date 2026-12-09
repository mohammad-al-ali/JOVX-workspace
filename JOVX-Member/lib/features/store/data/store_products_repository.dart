import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../home/domain/home_offer.dart';
import '../../member/data/member_repository.dart' show memberImageUrl;
import '../domain/store_catalog.dart';

/// Where the Store's product list comes from.
abstract interface class StoreProductsSource {
  /// One page of the products matching [query], in the server's order,
  /// starting at [offset].
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0});

  /// The categories the list can be narrowed to, in the server's order.
  Future<List<StoreCategory>> categories();
}

/// The Store's products from the Spring API. Both reads are public.
///
/// The server ranks the opening list (`sort=RECOMMENDED`: today's featured
/// gold partners first, partners and categories taking turns) and keeps it
/// the same all day, so the pages follow one another.
class StoreProductsRepository implements StoreProductsSource {
  static const pageSize = 20;

  final spring.JovxApi? _api;

  /// Only this store's products (a partner's page); null lists every store.
  final String? storeId;

  const StoreProductsRepository({spring.JovxApi? api, this.storeId})
    : _api = api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0}) => _call(
    () async {
      final answer = await _client.catalogController.publicSearch(
        q: query.text.isEmpty ? null : query.text,
        categoryId: query.categoryId,
        storeId: storeId,
        inStock: query.inStockOnly ? true : null,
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
    return HomeOffer(
      id: id,
      name: name,
      storeName: item.storeName ?? '',
      categoryId: item.categoryId ?? '',
      categoryName: item.categoryName ?? '',
      price: price,
      memberPrice: memberPrice,
      discountPercent: item.discountPercent ?? 0,
      points: item.points ?? 0,
      imageUrl: memberImageUrl(item.imageUrls?.firstOrNull),
      description: item.description?.trim() ?? '',
      outOfStock: item.outOfStock ?? false,
    );
  }
}
