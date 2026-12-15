import '../domain/partner_directory.dart';

/// Most pages of the public directory read to find one store.
const storeLookupMaxPages = 4;

/// Finds the Spring store [storeId] in the public directory. There is no
/// route for one store yet, so this pages through the list (50 per page, at
/// most [storeLookupMaxPages] pages). Null when the store is not in what was
/// read; a failing read throws, so a caller can tell "not found" from "could
/// not look".
///
/// With [latitude] and [longitude] (the member's position, only when the app
/// knows it) the server adds the store's distance. The position changes
/// nothing else: the pages and their order are the same.
Future<DirectoryStore?> readDirectoryStore(
  String storeId,
  PartnerDirectoryRepository directory, {
  double? latitude,
  double? longitude,
}) async {
  if (storeId.isEmpty) return null;
  var offset = 0;
  for (var page = 0; page < storeLookupMaxPages; page++) {
    final answer = await directory.stores(
      latitude: latitude,
      longitude: longitude,
      offset: offset,
    );
    for (final store in answer.items) {
      if (store.id == storeId) return store;
    }
    offset += answer.items.length;
    if (answer.items.isEmpty || offset >= answer.total) break;
  }
  return null;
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
