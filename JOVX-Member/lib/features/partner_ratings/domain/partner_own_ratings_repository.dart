import 'partner_ratings_repository.dart';

/// The signed-in partner's own ratings: the same view members see (visible
/// ratings only, the totals and one page, newest change first).
abstract interface class PartnerOwnRatingsRepository {
  /// The totals and the ratings from [offset]. Fails with a `JovxApiException`:
  /// `AUTH_REQUIRED` without a partner session, status 403 when the account may
  /// not read them, `PARTNER_NOT_FOUND`, `NETWORK_ERROR`.
  Future<PartnerRatingsPage> loadOwnRatings({int offset = 0, int limit = 20});
}
