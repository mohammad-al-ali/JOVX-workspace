import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../member/data/member_repository.dart' show memberImageUrls;
import '../domain/home_offer.dart';

/// The discounts from the Spring API. Both reads are public.
class HomeDiscountsRepository {
  static const homeLimit = 8;
  static const pageSize = 40;

  final spring.JovxApi? _api;
  const HomeDiscountsRepository({spring.JovxApi? api}) : _api = api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  /// The ready-ranked list for Home (`GET /public/home/top-discounts`).
  Future<List<HomeOffer>> top() => _call(() async {
    final answer = await _client.topDiscountController.topDiscounts(
      limit: homeLimit,
    );
    return [
      for (final item in answer.items ?? const <spring.TopDiscountItem>[])
        ?_offer(
          id: item.productId,
          name: item.name,
          storeId: item.storeId,
          storeName: item.storeName,
          categoryId: item.categoryId,
          categoryName: item.categoryName,
          price: item.priceAmount,
          memberPrice: item.memberPriceAmount,
          discountPercent: item.discountPercent,
          points: item.points,
          imageUrls: item.imageUrls,
          featured: item.featured,
        ),
    ];
  });

  /// Every discount, biggest first
  /// (`GET /public/products?sort=DISCOUNT_PERCENT_DESC`).
  Future<HomeOfferPage> all({String? categoryId, int offset = 0}) => _call(
    () async {
      final answer = await _client.catalogController.publicSearch(
        categoryId: categoryId,
        inStock: true,
        sort: spring.PublicSearchSort.discountPercentDesc,
        offset: offset,
        limit: pageSize,
      );
      final items = answer.items ?? const <spring.PublicProductView>[];
      // The order puts products without a discount last; they are not offers,
      // and nothing after the first of them can be one.
      final reachedUndiscounted = items.any(
        (item) => (item.discountPercent ?? 0) <= 0,
      );
      final next = offset + items.length;
      return HomeOfferPage(
        [
          for (final item in items)
            if ((item.discountPercent ?? 0) > 0)
              ?_offer(
                id: item.id,
                name: item.name,
                storeId: item.storeId,
                storeName: item.storeName,
                cityName: item.cityName,
                categoryId: item.categoryId,
                categoryName: item.categoryName,
                price: item.priceAmount,
                memberPrice: item.memberPriceAmount,
                discountPercent: item.discountPercent,
                points: item.points,
                imageUrls: item.imageUrls,
                description: item.description,
              ),
        ],
        nextOffset:
            reachedUndiscounted || items.isEmpty || next >= (answer.total ?? 0)
            ? null
            : next,
      );
    },
  );

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  /// Null for an item without what a card needs.
  static HomeOffer? _offer({
    required String? id,
    required String? name,
    required String? storeId,
    required String? storeName,
    required String? categoryId,
    required String? categoryName,
    required int? price,
    required int? memberPrice,
    required int? discountPercent,
    required int? points,
    required List<String>? imageUrls,
    String? cityName,
    String? description,
    bool? featured,
  }) {
    if (id == null || name == null || price == null || memberPrice == null) {
      return null;
    }
    final pictures = memberImageUrls(imageUrls);
    return HomeOffer(
      id: id,
      name: name,
      storeId: storeId?.trim() ?? '',
      storeName: storeName ?? '',
      cityName: cityName?.trim() ?? '',
      categoryId: categoryId ?? '',
      categoryName: categoryName ?? '',
      price: price,
      memberPrice: memberPrice,
      discountPercent: discountPercent ?? 0,
      points: points ?? 0,
      imageUrl: pictures.firstOrNull ?? '',
      imageUrls: pictures,
      description: description?.trim() ?? '',
      featured: featured ?? false,
    );
  }
}
