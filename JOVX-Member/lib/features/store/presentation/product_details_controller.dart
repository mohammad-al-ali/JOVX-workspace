import 'package:flutter/foundation.dart';

import '../../home/domain/home_offer.dart';
import '../../partners/domain/partner_directory.dart';
import '../domain/product_place_repository.dart';

/// What the page knows about where to get the product.
enum ProductPlaceStatus {
  /// The product names no store: there is no place to show.
  none,
  loading,
  found,

  /// The server answered and has no such store.
  notFound,

  /// The read failed; the member can try again.
  failed,
}

/// The product's page: the product as the list gave it, shown at once, and
/// the store's place, read on its own.
class ProductDetailsController extends ChangeNotifier {
  final HomeOffer offer;
  final ProductPlaceRepository places;

  /// The member's position when the app knows it; only sent to the server.
  final double? latitude;
  final double? longitude;

  ProductPlaceStatus status;
  DirectoryStore? store;

  int _turn = 0;
  bool _disposed = false;

  ProductDetailsController({
    required this.offer,
    required this.places,
    this.latitude,
    this.longitude,
  }) : status = offer.storeId.isEmpty
           ? ProductPlaceStatus.none
           : ProductPlaceStatus.loading;

  /// Reads the store (again after a failure). An answer that comes after the
  /// page was left, or after a newer read, is dropped.
  Future<void> load() async {
    if (offer.storeId.isEmpty) return;
    final turn = ++_turn;
    status = ProductPlaceStatus.loading;
    _notify();
    try {
      final found = await places.store(
        offer.storeId,
        latitude: latitude,
        longitude: longitude,
      );
      if (_disposed || turn != _turn) return;
      store = found;
      status = found == null
          ? ProductPlaceStatus.notFound
          : ProductPlaceStatus.found;
    } catch (_) {
      if (_disposed || turn != _turn) return;
      status = ProductPlaceStatus.failed;
    }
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
