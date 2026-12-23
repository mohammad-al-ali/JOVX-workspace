import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/config/api_config.dart';
import '../domain/product_review.dart';

/// [ProductReviewRepository] on `GET /admin/catalog/products?status=` and
/// `POST /admin/catalog/products/{id}/approve` / `/reject` / `/hide`.
final class ApiProductReviewRepository implements ProductReviewRepository {
  ApiProductReviewRepository(this.api, {this.baseUrl});

  final JovxApi api;

  /// Put in front of relative image addresses; defaults to the API's address.
  final String? baseUrl;

  @override
  Future<List<ReviewProduct>> list(ProductReviewStatus status) => _call(() async {
    final rows = await api.productReviewController.queue(status: _query(status));
    return [
      for (final row in rows)
        if ((row.id ?? '').isNotEmpty) _product(row),
    ];
  });

  @override
  Future<void> approve(String productId) =>
      _call(() => api.productReviewController.approve1(productId: productId));

  @override
  Future<void> reject(String productId, String reason) => _call(
    () => api.productReviewController.reject1(
      productId: productId,
      body: ReasonRequest(reason: reason.trim()),
    ),
  );

  @override
  Future<void> hide(String productId, String reason) => _call(
    () => api.productReviewController.hide2(
      productId: productId,
      body: ReasonRequest(reason: reason.trim()),
    ),
  );

  ReviewProduct _product(ProductView row) {
    final images = [...?row.images]..sort((a, b) => (a.position ?? 0).compareTo(b.position ?? 0));
    return ReviewProduct(
      id: row.id!,
      name: (row.name ?? '').trim(),
      storeName: (row.storeName ?? '').trim(),
      categoryName: (row.categoryName ?? '').trim(),
      description: (row.description ?? '').trim(),
      priceAmount: row.priceAmount ?? 0,
      memberPriceAmount: row.memberPriceAmount ?? 0,
      customMemberPrice: row.customMemberPrice ?? false,
      currency: row.currency ?? 'SYP',
      points: row.points ?? 0,
      memberPoints: row.memberPoints ?? 0,
      stockTracked: row.stockTracked ?? false,
      stock: row.stock,
      status: _status(row.reviewStatus?.toJson()),
      reviewReason: (row.reviewReason ?? '').trim(),
      published: row.published ?? true,
      visibleToMembers: row.visibleToMembers ?? false,
      imageUrls: [
        for (final image in images)
          if ((image.url ?? '').isNotEmpty) _absolute(image.url!),
      ],
      updatedAt: row.updatedAt,
    );
  }

  String _absolute(String url) => url.startsWith('/') ? '${baseUrl ?? ApiConfig.baseUrl}$url' : url;

  static QueueStatus _query(ProductReviewStatus status) => switch (status) {
    ProductReviewStatus.pending => QueueStatus.pending,
    ProductReviewStatus.approved => QueueStatus.approved,
    ProductReviewStatus.rejected => QueueStatus.rejected,
    ProductReviewStatus.hidden => QueueStatus.hidden,
  };

  static ProductReviewStatus? _status(String? value) => switch (value) {
    'PENDING' => ProductReviewStatus.pending,
    'APPROVED' => ProductReviewStatus.approved,
    'REJECTED' => ProductReviewStatus.rejected,
    'HIDDEN' => ProductReviewStatus.hidden,
    _ => null,
  };

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw ProductReviewException(switch (failure.code) {
        'PRODUCT_NOT_PENDING' => ProductReviewFailure.notPending,
        'PRODUCT_NOT_APPROVED' => ProductReviewFailure.notApproved,
        'PRODUCT_NOT_FOUND' => ProductReviewFailure.notFound,
        'REASON_REQUIRED' => ProductReviewFailure.reasonRequired,
        'INVALID_REQUEST' => ProductReviewFailure.invalidReason,
        _ when failure.isNetwork => ProductReviewFailure.network,
        _ when failure.isUnauthenticated => ProductReviewFailure.sessionEnded,
        _ when failure.isForbidden => ProductReviewFailure.forbidden,
        _ => ProductReviewFailure.unknown,
      });
    }
  }
}
