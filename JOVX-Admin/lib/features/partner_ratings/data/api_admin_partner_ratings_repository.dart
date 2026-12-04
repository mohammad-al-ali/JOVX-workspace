import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/partner_ratings.dart';

/// [AdminPartnerRatingsRepository] on the Spring API
/// (`/api/v1/admin/partner-ratings`, `/api/v1/admin/rating-reasons`).
final class ApiAdminPartnerRatingsRepository implements AdminPartnerRatingsRepository {
  ApiAdminPartnerRatingsRepository({required JovxApi api}) : _client = api.adminRatingController;

  final AdminRatingControllerClient _client;

  @override
  Future<PartnerRatingsPage> listRatings({
    String? partnerId,
    PartnerRatingStatus? status,
    required int offset,
    required int limit,
  }) =>
      _call(() async {
        final page = await _client.adminPartnerRatings(
          partnerId: partnerId,
          status: switch (status) {
            PartnerRatingStatus.visible => 'VISIBLE',
            PartnerRatingStatus.hidden => 'HIDDEN',
            null => null,
          },
          offset: offset,
          limit: limit,
        );
        return PartnerRatingsPage(items: [for (final view in page.items) _rating(view)], total: page.total);
      });

  @override
  Future<PartnerRating> hideRating(String id, {required String reason}) =>
      _call(() async => _rating(await _client.hidePartnerRating(id: id, body: HideRatingRequest(reason: reason))));

  @override
  Future<PartnerRating> restoreRating(String id) =>
      _call(() async => _rating(await _client.restorePartnerRating(id: id)));

  @override
  Future<List<RatingReason>> listReasons() =>
      _call(() async => [for (final view in await _client.adminRatingReasons()) _reason(view)]);

  @override
  Future<RatingReason> createReason({required String label}) => _call(
        () async => _reason(await _client.createRatingReason(body: CreateRatingReasonRequest(label: label))),
      );

  @override
  Future<RatingReason> updateReason(
    String id, {
    required String label,
    required bool active,
    required int sortOrder,
  }) =>
      _call(
        () async => _reason(
          await _client.updateRatingReason(
            id: id,
            body: UpdateRatingReasonRequest(label: label, active: active, sortOrder: sortOrder),
          ),
        ),
      );

  @override
  Future<List<RatingReason>> reorderReasons(List<String> ids) => _call(
        () async => [
          for (final view in await _client.reorderRatingReasons(body: ReorderRatingReasonsRequest(ids: ids)))
            _reason(view),
        ],
      );

  /// Runs one API call; whatever goes wrong leaves as a [PartnerRatingsFailure].
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw PartnerRatingsFailure.fromCode(failure.code, status: failure.status);
    } on Object {
      // An answer that is not the contract's shape.
      throw const PartnerRatingsFailure(PartnerRatingsFailureKind.unknown);
    }
  }

  static PartnerRating _rating(AdminRatingView view) => PartnerRating(
        id: view.id,
        partnerId: view.partnerId,
        partnerName: _text(view.partnerName),
        memberName: _text(view.memberName),
        stars: view.stars,
        reasonLabel: _text(view.reasonLabel),
        // Anything that is not plainly visible is shown as hidden: it is never presented as public.
        status: view.status.toJson() == 'VISIBLE' ? PartnerRatingStatus.visible : PartnerRatingStatus.hidden,
        hiddenReason: _text(view.hiddenReason),
        hiddenAt: view.hiddenAt,
        createdAt: view.createdAt,
        updatedAt: view.updatedAt,
      );

  static RatingReason _reason(RatingReasonView view) =>
      RatingReason(id: view.id, label: view.label, active: view.active, sortOrder: view.sortOrder);

  static String? _text(String? value) => value == null || value.trim().isEmpty ? null : value;
}
