import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../domain/partner_own_ratings_repository.dart';
import '../domain/partner_ratings_repository.dart';
import 'partner_rating_page_mapper.dart';

/// [PartnerOwnRatingsRepository] on the Spring API (`GET /api/v1/partner/ratings`,
/// role `PARTNER`).
///
/// The [api] is given, not read from the app container: it must carry the
/// partner's session, which does not exist on Spring yet (partner mode still
/// signs in on the legacy system). Wire it when partner sign-in moves.
final class ApiPartnerOwnRatingsRepository implements PartnerOwnRatingsRepository {
  ApiPartnerOwnRatingsRepository({required spring.JovxApi api}) : _api = api;

  /// The server accepts 1 to 50 ratings per page and offsets up to 10000.
  static const maxPageSize = 50;
  static const maxOffset = 10000;

  final spring.JovxApi _api;

  @override
  Future<PartnerRatingsPage> loadOwnRatings({int offset = 0, int limit = 20}) async {
    try {
      final page = await _api.partnerRatingController.partnerOwnRatings(
        offset: offset.clamp(0, maxOffset),
        limit: limit.clamp(1, maxPageSize),
      );
      return partnerRatingsPageFrom(page);
    } catch (error) {
      throw legacyApiException(error);
    }
  }
}
