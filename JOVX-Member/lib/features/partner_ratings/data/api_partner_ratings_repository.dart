import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../domain/partner_ratings_repository.dart';

/// [PartnerRatingsRepository] on the Spring API: the public ratings and reasons
/// (`/api/v1/public/partners/{partnerId}/ratings`, `/api/v1/public/rating-reasons`)
/// and the signed-in account's own rating (`/api/v1/member/partners/{partnerId}/rating`).
final class ApiPartnerRatingsRepository implements PartnerRatingsRepository {
  ApiPartnerRatingsRepository({SessionStore? sessions, spring.JovxApi? api})
      : _sessions = sessions ?? SessionStore(),
        _api = api;

  /// The server accepts 1 to 50 ratings per page.
  static const maxPageSize = 50;

  final SessionStore _sessions;
  final spring.JovxApi? _api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<PartnerRatingsPage> loadRatings(String partnerId, {int offset = 0, int limit = 20}) async {
    final page = await _call(
      () => _client.publicRatingController.publicPartnerRatings(
        partnerId: partnerId,
        offset: offset < 0 ? 0 : offset,
        limit: limit.clamp(1, maxPageSize),
      ),
    );
    return PartnerRatingsPage(
      summary: PartnerRatingSummary(
        average: page.average?.toDouble(),
        count: page.count,
        distribution: {for (final entry in page.distribution) entry.stars: entry.count},
      ),
      items: [
        for (final item in page.items)
          PartnerRatingItem(
            memberName: item.memberName,
            stars: item.stars,
            reasonLabel: item.reasonLabel,
            updatedAt: item.updatedAt.toLocal(),
          ),
      ],
    );
  }

  @override
  Future<List<RatingReason>> loadReasons() async {
    final reasons = await _call(() => _client.publicRatingController.publicRatingReasons());
    return [for (final reason in reasons) RatingReason(id: reason.id, label: reason.label)];
  }

  @override
  Future<MyPartnerRating?> loadMine(String partnerId) async {
    try {
      return _mine(await _signedIn(() => _client.memberRatingController.getMyPartnerRating(partnerId: partnerId)));
    } on JovxApiException catch (error) {
      // The server answers 404 with this code while the account has not rated the partner.
      if (error.code == 'RATING_NOT_FOUND') return null;
      rethrow;
    }
  }

  @override
  Future<MyPartnerRating> saveMine(String partnerId, {required int stars, String? reasonId}) async => _mine(
        await _signedIn(
          () => _client.memberRatingController.ratePartner(
            partnerId: partnerId,
            body: spring.RateRequest(stars: stars, reasonId: reasonId),
          ),
        ),
      );

  MyPartnerRating _mine(spring.MemberRatingView view) => MyPartnerRating(
        stars: view.stars,
        reasonId: view.reasonId,
        reasonLabel: view.reasonLabel,
        hidden: view.hidden,
        updatedAt: view.updatedAt.toLocal(),
      );

  /// The member session is also what a family account signs in with, so both pass.
  Future<T> _signedIn<T>(Future<T> Function() request) async {
    if (await _sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    return _call(request);
  }

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}
