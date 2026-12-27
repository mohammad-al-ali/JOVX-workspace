import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_cart_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/cart_repository.dart';

/// The Arabic sentence for what the server (or the network) answered.
String cartErrorText(Object error) =>
    (error is JovxApiException ? JovxCartStrings.errors[error.code] : null) ?? JovxCartStrings.unknownError;

/// The cart screen's state: what the server answered last.
class CartController extends ChangeNotifier {
  CartController({required this.repository});

  final CartRepository repository;

  List<CartStore>? stores;
  String? error;
  bool busy = false;
  bool _disposed = false;

  Future<void> load() => _run(repository.load);

  Future<void> setQuantity(CartLine line, int quantity) => quantity < 1
      ? remove(line)
      : _run(() => repository.setQuantity(line.productId, quantity));

  Future<void> remove(CartLine line) => _run(() => repository.remove(line.productId));

  Future<void> _run(Future<List<CartStore>> Function() request) async {
    if (busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      stores = await request();
    } catch (e) {
      error = cartErrorText(e);
    }
    busy = false;
    _notify();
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

/// Adds one more of a product and answers the quantity now in the cart.
Future<int> addOneToCart(CartRepository repository, String productId) async {
  int quantityIn(List<CartStore> stores) => [
    for (final store in stores)
      for (final line in store.lines)
        if (line.productId == productId) line.quantity,
  ].fold(0, (sum, quantity) => sum + quantity);

  final next = quantityIn(await repository.load()) + 1;
  await repository.setQuantity(productId, next);
  return next;
}
