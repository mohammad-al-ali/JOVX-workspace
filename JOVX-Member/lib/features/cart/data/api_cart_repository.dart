import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/cart_repository.dart';

/// [CartRepository] on `/api/v1/member/cart` with the member's session. Failures are thrown
/// as the app's [JovxApiException].
class ApiCartRepository implements CartRepository {
  const ApiCartRepository({spring.JovxApi? api}) : _api = api;

  final spring.JovxApi? _api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<List<CartStore>> load() => _call(() => _client.cartController.memberCart());

  @override
  Future<List<CartStore>> setQuantity(String productId, int quantity) => _call(
    () => _client.cartController.putCartItem(
      productId: productId,
      body: spring.CartItemRequest(quantity: quantity),
    ),
  );

  @override
  Future<List<CartStore>> remove(String productId) =>
      _call(() => _client.cartController.removeCartItem(productId: productId));

  Future<List<CartStore>> _call(Future<spring.CartView> Function() request) async {
    try {
      return storesFromCartView(await request());
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}

/// The cart as the server returns it, shaped for the screens.
List<CartStore> storesFromCartView(spring.CartView view) => [
  for (final store in view.stores ?? const <spring.CartStoreView>[])
    CartStore(
      storeId: store.storeId ?? '',
      storeName: (store.storeName ?? '').trim(),
      expiresAt: store.expiresAt,
      lines: [
        for (final line in store.items ?? const <spring.CartLineView>[])
          CartLine(
            productId: line.productId ?? '',
            name: (line.name ?? '').trim(),
            quantity: line.quantity ?? 0,
            price: line.priceAmount ?? 0,
            memberPrice: line.memberPrice ?? 0,
            imageUrl: line.coverImageUrl ?? '',
            outOfStock: line.outOfStock ?? false,
            available: line.available ?? false,
          ),
      ],
    ),
];
