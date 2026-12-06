import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/config/api_config.dart';
import '../domain/store_categories.dart';

/// [StoreCategoryRepository] on `/admin/store-categories`.
final class ApiStoreCategoryRepository implements StoreCategoryRepository {
  ApiStoreCategoryRepository(this.api, {this.baseUrl});

  final JovxApi api;

  /// Where relative icon paths live; the API server by default.
  final String? baseUrl;

  StoreCategoryAdminControllerClient get _client =>
      api.storeCategoryAdminController;

  @override
  Future<List<AdminStoreCategory>> categories() =>
      _call(() async => [for (final view in await _client.adminStoreCategories()) _category(view)]);

  @override
  Future<AdminStoreCategory> create(String name, {required String requestId}) =>
      _call(() async => _category(
            await _client.createStoreCategory(
              body: CreateStoreCategoryRequest(requestId: requestId, name: name),
            ),
          ));

  @override
  Future<AdminStoreCategory> rename(String id, String name) => _call(
        () async => _category(
          await _client.renameStoreCategory(
            categoryId: id,
            body: RenameStoreCategoryRequest(name: name),
          ),
        ),
      );

  @override
  Future<AdminStoreCategory> setHidden(String id, bool hidden) => _call(
        () async => _category(
          await _client.setStoreCategoryVisibility(
            categoryId: id,
            body: StoreCategoryVisibilityRequest(hidden: hidden),
          ),
        ),
      );

  @override
  Future<AdminStoreCategory> uploadIcon(String id, String filePath) => _call(
        () async => _category(
          await _client.uploadStoreCategoryIcon(
            categoryId: id,
            body: FormData.fromMap({
              'file': await MultipartFile.fromFile(
                filePath,
                filename: filePath.split(RegExp(r'[\\/]')).last,
                contentType: DioMediaType(
                  'image',
                  filePath.toLowerCase().endsWith('.png') ? 'png' : 'jpeg',
                ),
              ),
            }),
          ),
        ),
      );

  @override
  Future<List<AdminStoreCategory>> reorder(List<String> ids) => _call(
        () async => [
          for (final view in await _client.reorderStoreCategories(
            body: ReorderStoreCategoriesRequest(ids: ids),
          ))
            _category(view),
        ],
      );

  @override
  Future<void> delete(String id) =>
      _call(() => _client.deleteStoreCategory(categoryId: id));

  AdminStoreCategory _category(StoreCategoryView view) => AdminStoreCategory(
        id: view.id,
        name: view.name,
        iconUrl: _absolute(view.iconUrl),
        sortOrder: view.sortOrder,
        hidden: view.hidden,
        storeCount: view.storeCount,
        listedStoreCount: view.listedStoreCount,
      );

  /// Local image storage answers a path on the API server.
  String? _absolute(String? url) {
    final value = url?.trim() ?? '';
    if (value.isEmpty) return null;
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final base = baseUrl ?? ApiConfig.baseUrl;
    return value.startsWith('/') ? '$base$value' : '$base/$value';
  }

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw StoreCategoryException(switch (failure.code) {
        'CATEGORY_NAME_TAKEN' => StoreCategoryFailure.nameTaken,
        'INVALID_CATEGORY_NAME' => StoreCategoryFailure.invalidName,
        'CATEGORY_HAS_STORES' => StoreCategoryFailure.hasStores,
        'CATEGORY_NOT_FOUND' => StoreCategoryFailure.notFound,
        'INVALID_ORDER' => StoreCategoryFailure.invalidOrder,
        'IMAGE_TOO_LARGE' => StoreCategoryFailure.imageTooLarge,
        'IMAGE_TYPE_NOT_ALLOWED' ||
        'IMAGE_UNREADABLE' => StoreCategoryFailure.imageType,
        'IMAGE_UPLOAD_IN_PROGRESS' ||
        'IMAGE_PROCESSING_BUSY' => StoreCategoryFailure.imageBusy,
        'IMAGE_STORAGE_FAILED' ||
        'IMAGE_STORAGE_NOT_CONFIGURED' => StoreCategoryFailure.imageStorage,
        _ when failure.isNetwork => StoreCategoryFailure.network,
        _ when failure.isForbidden => StoreCategoryFailure.forbidden,
        _ => StoreCategoryFailure.unknown,
      });
    }
  }
}
