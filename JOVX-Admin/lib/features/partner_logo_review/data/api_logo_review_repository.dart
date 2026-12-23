import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/partner_logo_review.dart';

/// [LogoReviewRepository] on `GET /admin/partners?logoReview=PENDING`, `GET /admin/partners/{id}` and
/// `POST /admin/partners/{partnerId}/stores/{storeId}/logo/approval` / `/rejection`.
final class ApiLogoReviewRepository implements LogoReviewRepository {
  ApiLogoReviewRepository(this.api);

  final JovxApi api;

  /// The server's largest page; more waiting partners than this are not expected.
  static const _limit = 100;

  @override
  Future<List<PendingLogo>> pending() => _call(() async {
    final rows = await api.partnerManagementController.list1(logoReview: 'PENDING', offset: 0, limit: _limit);
    final ids = {for (final row in rows) if ((row.partnerId ?? '').isNotEmpty) row.partnerId!};
    // The list has no store ids or pictures: one read per partner that has a logo waiting.
    final details = await Future.wait([
      for (final id in ids) api.partnerManagementController.detail(partnerId: id),
    ]);
    return [
      for (final detail in details)
        for (final store in detail.stores ?? const <StoreDetail>[])
          if ((store.id ?? '').isNotEmpty &&
              (store.pendingLogoUrl ?? '').isNotEmpty &&
              store.logoReviewStatus?.toJson() == 'PENDING')
            PendingLogo(
              partnerId: detail.partnerId ?? '',
              storeId: store.id!,
              storeName: (store.name ?? '').trim(),
              ownerName: (detail.ownerName ?? '').trim(),
              pendingLogoUrl: store.pendingLogoUrl!,
              currentLogoUrl: (store.logoUrl ?? '').isEmpty ? null : store.logoUrl,
            ),
    ];
  });

  @override
  Future<void> approve(String partnerId, String storeId) =>
      _call(() => api.storeLogoController.approveStoreLogo(partnerId: partnerId, storeId: storeId));

  @override
  Future<void> reject(String partnerId, String storeId, String reason) => _call(
    () => api.storeLogoController.rejectStoreLogo(
      partnerId: partnerId,
      storeId: storeId,
      body: LogoRejectionRequest(reason: reason.trim()),
    ),
  );

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw LogoReviewException(switch (failure.code) {
        'LOGO_NOT_PENDING' => LogoReviewFailure.notPending,
        'PARTNER_NOT_FOUND' || 'STORE_NOT_FOUND' => LogoReviewFailure.notFound,
        'INVALID_REQUEST' => LogoReviewFailure.invalidReason,
        _ when failure.isNetwork => LogoReviewFailure.network,
        _ when failure.isUnauthenticated => LogoReviewFailure.sessionEnded,
        _ when failure.isForbidden => LogoReviewFailure.forbidden,
        _ => LogoReviewFailure.unknown,
      });
    }
  }
}
