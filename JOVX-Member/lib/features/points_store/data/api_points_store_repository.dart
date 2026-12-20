import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../../../core/storage/session_store.dart';
import '../../member/data/member_repository.dart' show memberImageUrl;
import '../domain/points_store_repository.dart';

/// Makes the repository the screens use. Replaced in tests of code that opens a
/// screen by itself (a notification tap).
PointsStoreRepository Function() pointsStoreRepositoryFactory = ApiPointsStoreRepository.new;

/// [PointsStoreRepository] on the Spring API: `GET /api/v1/public/rewards/products`
/// and `GET`/`POST /api/v1/member/rewards/reservations`.
final class ApiPointsStoreRepository implements PointsStoreRepository {
  ApiPointsStoreRepository({SessionStore? sessions, spring.JovxApi? api})
      : _sessions = sessions ?? SessionStore(),
        _api = api;

  final SessionStore _sessions;
  final spring.JovxApi? _api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<PointsStoreProductPage> products({int offset = 0, int limit = 20}) async {
    // Public: a visitor reads it too, so no session is needed.
    final page = await _call(() => _client.publicRewardsController.publicRewardProducts(offset: offset, limit: limit));
    return PointsStoreProductPage(
      items: [for (final p in page.items) _product(p)],
      hasMore: page.offset + page.items.length < page.total,
    );
  }

  @override
  Future<RewardReservation> reserve({required String requestId, required String productId}) async {
    await _requireSession();
    final view = await _call(
      () => _client.memberRewardsController.reserveReward(
        body: spring.ReserveRequest(requestId: requestId, productId: productId),
      ),
    );
    return _reservation(view);
  }

  @override
  Future<RewardReservationPage> myReservations({int offset = 0, int limit = 20}) async {
    await _requireSession();
    final page = await _call(
      () => _client.memberRewardsController.myRewardReservations(offset: offset, limit: limit),
    );
    return RewardReservationPage(
      items: [for (final r in page.items) _reservation(r)],
      hasMore: page.offset + page.items.length < page.total,
    );
  }

  PointsStoreProduct _product(spring.PublicRewardProduct p) => PointsStoreProduct(
        id: p.id,
        name: p.name,
        description: p.description,
        imageUrl: memberImageUrl(p.imageUrl),
        pointsPrice: p.pointsPrice,
        pickupPlace: p.pickupPlace,
        pickupMonths: p.pickupMonths,
      );

  RewardReservation _reservation(spring.RewardReservationView v) => RewardReservation(
        id: v.id,
        status: switch (v.status.toJson()) {
          'READY' => RewardReservationStatus.ready,
          'DELIVERED' => RewardReservationStatus.delivered,
          'EXPIRED' => RewardReservationStatus.expired,
          'CANCELLED' => RewardReservationStatus.cancelled,
          _ => RewardReservationStatus.unknown,
        },
        productId: v.productId,
        productName: v.productName,
        imageUrl: memberImageUrl(v.imageUrl),
        pointsPaid: v.pointsPaid,
        pickupPlace: v.pickupPlace,
        reservedAt: v.reservedAt.toUtc(),
        lastDay: _day(v.lastDay) ?? damascusDay(v.expiresAt),
        expiresAt: v.expiresAt.toUtc(),
        deliveredAt: v.deliveredAt?.toUtc(),
        expiredAt: v.expiredAt?.toUtc(),
        cancelledAt: v.cancelledAt?.toUtc(),
        cancelReason: (v.cancelReason ?? '').trim().isEmpty ? null : v.cancelReason!.trim(),
      );

  /// The server's calendar date as a day (UTC midnight), with no time zone shift.
  DateTime? _day(String text) {
    final p = DateTime.tryParse(text);
    return p == null ? null : DateTime.utc(p.year, p.month, p.day);
  }

  Future<void> _requireSession() async {
    if (await _sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
  }

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}
