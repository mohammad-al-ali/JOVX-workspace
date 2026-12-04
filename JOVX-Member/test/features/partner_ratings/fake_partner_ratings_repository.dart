import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/domain/partner_ratings_repository.dart';

final ratedAt = DateTime(2026, 12, 4, 10);

const reasons = [
  RatingReason(id: 'r-service', label: 'الخدمة ضعيفة'),
  RatingReason(id: 'r-price', label: 'الأسعار مرتفعة'),
];

PartnerRatingItem ratingItem(int index, {int stars = 5, String? reasonLabel}) => PartnerRatingItem(
      memberName: 'عضو $index',
      stars: stars,
      reasonLabel: reasonLabel,
      updatedAt: ratedAt,
    );

/// Serves [all] in pages, as the server would, and records what it was asked.
class FakePartnerRatingsRepository implements PartnerRatingsRepository {
  FakePartnerRatingsRepository({List<PartnerRatingItem>? all, this.mine, this.signedIn = true})
      : all = all ?? <PartnerRatingItem>[];

  List<PartnerRatingItem> all;
  MyPartnerRating? mine;
  bool signedIn;

  Object? ratingsFailure;
  Object? reasonsFailure;
  Object? saveFailure;

  /// The server's count, when it should differ from what [all] holds.
  int? countOverride;

  final ratingCalls = <({int offset, int limit})>[];
  final saveCalls = <({int stars, String? reasonId})>[];
  int reasonCalls = 0;

  /// When set, [saveMine] waits for it.
  Future<void>? saveGate;

  @override
  Future<PartnerRatingsPage> loadRatings(String partnerId, {int offset = 0, int limit = 20}) async {
    ratingCalls.add((offset: offset, limit: limit));
    if (ratingsFailure != null) throw ratingsFailure!;
    final distribution = <int, int>{};
    for (final item in all) {
      distribution[item.stars] = (distribution[item.stars] ?? 0) + 1;
    }
    return PartnerRatingsPage(
      summary: PartnerRatingSummary(
        average: all.isEmpty ? null : all.fold<int>(0, (sum, item) => sum + item.stars) / all.length,
        count: countOverride ?? all.length,
        distribution: distribution,
      ),
      items: all.skip(offset).take(limit).toList(),
    );
  }

  @override
  Future<List<RatingReason>> loadReasons() async {
    reasonCalls++;
    if (reasonsFailure != null) throw reasonsFailure!;
    return reasons;
  }

  @override
  Future<MyPartnerRating?> loadMine(String partnerId) async {
    if (!signedIn) throw JovxApiException('AUTH_REQUIRED');
    return mine;
  }

  @override
  Future<MyPartnerRating> saveMine(String partnerId, {required int stars, String? reasonId}) async {
    saveCalls.add((stars: stars, reasonId: reasonId));
    if (saveGate != null) await saveGate;
    if (!signedIn) throw JovxApiException('AUTH_REQUIRED');
    if (saveFailure != null) throw saveFailure!;
    final label = reasons.where((reason) => reason.id == reasonId).map((reason) => reason.label).firstOrNull;
    all = [ratingItem(0, stars: stars, reasonLabel: label), ...all];
    return mine = MyPartnerRating(stars: stars, reasonId: reasonId, reasonLabel: label, updatedAt: ratedAt);
  }
}
