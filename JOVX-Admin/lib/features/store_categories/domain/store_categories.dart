/// A store category as administration manages it (owner decisions
/// 2026-12-04). The server owns every rule: names, order, who may delete.
class AdminStoreCategory {
  final String id;
  final String name;

  /// Absolute address of the uploaded icon; null without one.
  final String? iconUrl;
  final int sortOrder;
  final bool hidden;

  /// Every store of the category, whatever its status.
  final int storeCount;

  /// The stores members see in the partners list.
  final int listedStoreCount;

  const AdminStoreCategory({
    required this.id,
    required this.name,
    this.iconUrl,
    this.sortOrder = 0,
    this.hidden = false,
    this.storeCount = 0,
    this.listedStoreCount = 0,
  });

  /// Only an empty category can be deleted; the others are hidden instead.
  bool get deletable => storeCount == 0;
}

/// Why the server refused a change, in its terms.
enum StoreCategoryFailure {
  nameTaken,
  invalidName,
  hasStores,
  notFound,
  invalidOrder,
  imageTooLarge,
  imageType,
  imageBusy,
  imageStorage,
  forbidden,
  network,
  unknown,
}

final class StoreCategoryException implements Exception {
  final StoreCategoryFailure reason;
  const StoreCategoryException(this.reason);
}

abstract interface class StoreCategoryRepository {
  /// Every category, hidden ones included, in display order.
  Future<List<AdminStoreCategory>> categories();

  /// A new visible category without icon, after the last one. Retrying with
  /// the same [requestId] returns the category already created.
  Future<AdminStoreCategory> create(String name, {required String requestId});

  Future<AdminStoreCategory> rename(String id, String name);

  Future<AdminStoreCategory> setHidden(String id, bool hidden);

  /// Uploads the picture at [filePath] (JPEG or PNG, up to 2 MB).
  Future<AdminStoreCategory> uploadIcon(String id, String filePath);

  /// Every category id once, in the new order; answers them in that order.
  Future<List<AdminStoreCategory>> reorder(List<String> ids);

  Future<void> delete(String id);
}
