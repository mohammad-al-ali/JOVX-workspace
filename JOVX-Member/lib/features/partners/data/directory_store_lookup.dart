import '../domain/partner_directory.dart';

/// The Spring store [storeId] from the server's single-store route. Null when
/// the server has no such store (or [storeId] is empty: nothing is asked); a
/// failing read throws, so a caller can tell "not found" from "could not
/// look".
///
/// With [latitude] and [longitude] (the member's position, only when the app
/// knows it) the server adds the store's distance; the position changes
/// nothing else.
Future<DirectoryStore?> readDirectoryStore(
  String storeId,
  PartnerDirectoryRepository directory, {
  double? latitude,
  double? longitude,
}) async {
  if (storeId.isEmpty) return null;
  return directory.store(storeId, latitude: latitude, longitude: longitude);
}

/// [readDirectoryStore] for a caller that only needs the store or nothing:
/// null when it is not found or the network fails.
Future<DirectoryStore?> findDirectoryStore(
  String storeId,
  PartnerDirectoryRepository directory, {
  double? latitude,
  double? longitude,
}) async {
  try {
    return await readDirectoryStore(
      storeId,
      directory,
      latitude: latitude,
      longitude: longitude,
    );
  } catch (_) {
    return null;
  }
}
