import '../../partners/data/directory_store_lookup.dart';
import '../../partners/data/partner_directory_repository.dart';
import '../../partners/domain/partner_directory.dart';
import '../domain/product_place_repository.dart';

/// The product's store, read from the public directory (there is no route for
/// one store yet; this is the one place to change when there is).
class DirectoryProductPlaceRepository implements ProductPlaceRepository {
  final PartnerDirectoryRepository directory;
  const DirectoryProductPlaceRepository({
    this.directory = const SpringPartnerDirectoryRepository(),
  });

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) => readDirectoryStore(
    storeId,
    directory,
    latitude: latitude,
    longitude: longitude,
  );
}
