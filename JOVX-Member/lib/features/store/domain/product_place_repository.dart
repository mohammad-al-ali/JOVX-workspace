import '../../partners/domain/partner_directory.dart';

/// Where a product's store is: its address, its place on the map and, when the
/// member's position is known, its distance.
abstract interface class ProductPlaceRepository {
  /// The store [storeId], or null when the server does not have it. A read
  /// that fails throws, so a caller can tell "no such store" from "could not
  /// look".
  ///
  /// [latitude] and [longitude] are the member's position, passed only when
  /// the app knows it, so that the server adds the distance. The phone never
  /// works the distance out itself.
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  });
}
