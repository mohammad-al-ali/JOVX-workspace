import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/config/api_config.dart';
import '../domain/points_store.dart';

/// Page size asked from the server for every list.
const pointsStorePageSize = 20;

/// [PointsStoreRepository] on `/admin/rewards/...`.
final class ApiPointsStoreRepository implements PointsStoreRepository {
  ApiPointsStoreRepository(this.api, {this.baseUrl});

  final JovxApi api;

  /// Where relative picture paths live; the API server by default.
  final String? baseUrl;

  RewardAdministrationControllerClient get _admin =>
      api.rewardAdministrationController;
  RewardPickupControllerClient get _pickup => api.rewardPickupController;

  @override
  Future<PointsStorePage<RewardProduct>> products({
    String search = '',
    RewardVisibility? visibility,
    int offset = 0,
  }) =>
      _call(() async {
        final text = search.trim();
        final page = await _admin.adminRewardProducts(
          visibility: switch (visibility) {
            RewardVisibility.published => AdminRewardProductsVisibility.published,
            RewardVisibility.hidden => AdminRewardProductsVisibility.hidden,
            null => null,
          },
          search: text.isEmpty ? null : text,
          offset: offset,
          limit: pointsStorePageSize,
        );
        return PointsStorePage(
          items: [for (final view in page.items) _product(view)],
          total: page.total,
        );
      });

  @override
  Future<RewardProduct> createProduct(
    RewardProductDraft draft, {
    required bool published,
    required String requestId,
  }) => _call(
    () async => _product(
      await _admin.createRewardProduct(
        body: CreateRewardProductRequest(
          requestId: requestId,
          name: draft.name,
          description: draft.description,
          pointsPrice: draft.pointsPrice,
          stock: draft.stock,
          pickupPlace: draft.pickupPlace,
          pickupMonths: draft.pickupMonths,
          visibility: published
              ? CreateRewardProductRequestVisibility.published
              : CreateRewardProductRequestVisibility.hidden,
        ),
      ),
    ),
  );

  @override
  Future<RewardProduct> product(String id) =>
      _call(() async => _product(await _admin.adminRewardProduct(productId: id)));

  @override
  Future<RewardProduct> updateProduct(
    String id,
    RewardProductDraft draft, {
    required int expectedStock,
  }) => _call(
    () async => _product(
      await _admin.updateRewardProduct(
        productId: id,
        body: UpdateRewardProductRequest(
          name: draft.name,
          description: draft.description,
          pointsPrice: draft.pointsPrice,
          stock: draft.stock,
          expectedStock: expectedStock,
          pickupPlace: draft.pickupPlace,
          pickupMonths: draft.pickupMonths,
        ),
      ),
    ),
  );

  @override
  Future<RewardProduct> uploadImage(String id, String filePath) => _call(
    () async => _product(
      await _admin.uploadRewardProductImage(
        productId: id,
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
  Future<RewardProduct> setPublished(String id, bool published) => _call(
    () async => _product(
      await _admin.setRewardProductVisibility(
        productId: id,
        body: RewardVisibilityRequest(
          visibility: published
              ? RewardVisibilityRequestVisibility.published
              : RewardVisibilityRequestVisibility.hidden,
        ),
      ),
    ),
  );

  @override
  Future<PointsStorePage<RewardReservation>> reservations({
    ReservationStatus? status,
    String? search,
    int offset = 0,
  }) => _call(() async {
    final text = search?.trim() ?? '';
    final page = await _admin.adminRewardReservations(
      status: switch (status) {
        ReservationStatus.ready => AdminRewardReservationsStatus.ready,
        ReservationStatus.delivered => AdminRewardReservationsStatus.delivered,
        ReservationStatus.expired => AdminRewardReservationsStatus.expired,
        ReservationStatus.cancelled => AdminRewardReservationsStatus.cancelled,
        _ => null,
      },
      search: text.isEmpty ? null : text,
      offset: offset,
      limit: pointsStorePageSize,
    );
    return PointsStorePage(
      items: [for (final view in page.items) _reservation(view)],
      total: page.total,
    );
  });

  @override
  Future<RewardReservation> cancel(String reservationId, String reason) =>
      _call(
        () async => _reservation(
          await _admin.cancelRewardReservation(
            reservationId: reservationId,
            body: CancelReservationRequest(reason: reason),
          ),
        ),
      );

  @override
  Future<PickupScan> scan(String code) => _call(() async {
    final view = await _pickup.scanRewardPickup(
      body: PickupScanRequest(code: code),
    );
    return PickupScan(
      id: view.scanId,
      expiresAt: view.expiresAt,
      member: ScannedMember(
        name: view.member.name,
        memberNumber: view.member.memberNumber,
        maskedCard: view.member.maskedCard,
      ),
      reservations: [
        for (final item in view.reservations)
          PickupReservation(
            id: item.id,
            productName: item.productName,
            pointsPaid: item.pointsPaid,
            pickupPlace: item.pickupPlace,
            lastDay: item.lastDay,
          ),
      ],
    );
  });

  @override
  Future<RewardReservation> deliver(String scanId, String reservationId) =>
      _call(
        () async => _reservation(
          await _pickup.deliverRewardReservation(
            scanId: scanId,
            body: DeliverRequest(reservationId: reservationId),
          ),
        ),
      );

  RewardProduct _product(AdminRewardProductView view) => RewardProduct(
    id: view.id,
    name: view.name,
    description: view.description,
    imageUrl: _absolute(view.imageUrl),
    pointsPrice: view.pointsPrice,
    stock: view.stock,
    pickupPlace: view.pickupPlace,
    pickupMonths: view.pickupMonths,
    visibility: view.visibility.toJson() == 'PUBLISHED'
        ? RewardVisibility.published
        : RewardVisibility.hidden,
    shown: view.shown,
  );

  RewardReservation _reservation(AdminReservationView view) =>
      RewardReservation(
        id: view.id,
        status: switch (view.status.toJson()) {
          'READY' => ReservationStatus.ready,
          'DELIVERED' => ReservationStatus.delivered,
          'EXPIRED' => ReservationStatus.expired,
          'CANCELLED' => ReservationStatus.cancelled,
          _ => ReservationStatus.unknown,
        },
        productName: view.productName,
        pointsPaid: view.pointsPaid,
        pickupPlace: view.pickupPlace,
        reservedAt: view.reservedAt,
        lastDay: view.lastDay,
        memberName: view.memberName,
        memberNumber: view.memberNumber,
        deliveredAt: view.deliveredAt,
        deliveredByName: view.deliveredByName,
        expiredAt: view.expiredAt,
        cancelledAt: view.cancelledAt,
        cancelledByName: view.cancelledByName,
        cancelReason: view.cancelReason,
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
      throw PointsStoreException(switch (failure.code) {
        'REWARD_STOCK_CHANGED' => PointsStoreFailure.stockChanged,
        'REWARD_PRODUCT_NOT_FOUND' => PointsStoreFailure.productNotFound,
        'INVALID_REWARD_NAME' => PointsStoreFailure.invalidName,
        'INVALID_REWARD_DESCRIPTION' => PointsStoreFailure.invalidDescription,
        'INVALID_REWARD_PRICE' => PointsStoreFailure.invalidPrice,
        'INVALID_REWARD_STOCK' => PointsStoreFailure.invalidStock,
        'INVALID_PICKUP_PLACE' => PointsStoreFailure.invalidPickupPlace,
        'INVALID_PICKUP_MONTHS' => PointsStoreFailure.invalidPickupMonths,
        'IMAGE_TOO_LARGE' => PointsStoreFailure.imageTooLarge,
        'IMAGE_TYPE_NOT_ALLOWED' ||
        'IMAGE_UNREADABLE' => PointsStoreFailure.imageType,
        'IMAGE_UPLOAD_IN_PROGRESS' ||
        'IMAGE_PROCESSING_BUSY' => PointsStoreFailure.imageBusy,
        'IMAGE_STORAGE_FAILED' ||
        'IMAGE_STORAGE_NOT_CONFIGURED' => PointsStoreFailure.imageStorage,
        'INVALID_CANCEL_REASON' => PointsStoreFailure.invalidCancelReason,
        'REWARD_RESERVATION_NOT_FOUND' => PointsStoreFailure.reservationNotFound,
        'REWARD_ALREADY_DELIVERED' => PointsStoreFailure.alreadyDelivered,
        'REWARD_EXPIRED' => PointsStoreFailure.reservationExpired,
        'REWARD_CANCELLED' => PointsStoreFailure.reservationCancelled,
        'REWARD_DEADLINE_PASSED' => PointsStoreFailure.deadlinePassed,
        'REWARD_FAMILY_CODE_NOT_ALLOWED' =>
          PointsStoreFailure.familyCodeNotAllowed,
        'MEMBER_SCAN_INVALID' => PointsStoreFailure.scanInvalid,
        'SCAN_NOT_FOUND' => PointsStoreFailure.scanNotFound,
        'SCAN_EXPIRED' => PointsStoreFailure.scanExpired,
        'MEMBERSHIP_EXPIRED' => PointsStoreFailure.membershipExpired,
        'CARD_NOT_ACTIVE' => PointsStoreFailure.cardNotActive,
        'INVALID_REQUEST' => PointsStoreFailure.invalidRequest,
        'INVALID_QUERY' ||
        'INVALID_REWARD_STATUS' ||
        'INVALID_DATE_RANGE' => PointsStoreFailure.invalidQuery,
        _ when failure.isNetwork => PointsStoreFailure.network,
        _ when failure.isForbidden => PointsStoreFailure.forbidden,
        _ => PointsStoreFailure.unknown,
      });
    }
  }
}
