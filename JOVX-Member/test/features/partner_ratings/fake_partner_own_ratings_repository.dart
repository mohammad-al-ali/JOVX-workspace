import 'package:jovx_flutter_clean/features/partner_ratings/domain/partner_own_ratings_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/domain/partner_ratings_repository.dart';

/// Serves [all] in pages, as the server would, and records what it was asked.
class FakePartnerOwnRatingsRepository implements PartnerOwnRatingsRepository {
  FakePartnerOwnRatingsRepository({List<PartnerRatingItem>? all}) : all = all ?? <PartnerRatingItem>[];

  List<PartnerRatingItem> all;

  /// Thrown by the next reads while set.
  Object? failure;

  /// When set, a read waits for it.
  Future<void>? gate;

  final calls = <({int offset, int limit})>[];

  @override
  Future<PartnerRatingsPage> loadOwnRatings({int offset = 0, int limit = 20}) async {
    calls.add((offset: offset, limit: limit));
    if (gate != null) await gate;
    if (failure != null) throw failure!;
    final distribution = <int, int>{};
    for (final item in all) {
      distribution[item.stars] = (distribution[item.stars] ?? 0) + 1;
    }
    return PartnerRatingsPage(
      summary: PartnerRatingSummary(
        average: all.isEmpty ? null : all.fold<int>(0, (sum, item) => sum + item.stars) / all.length,
        count: all.length,
        distribution: distribution,
      ),
      items: all.skip(offset).take(limit).toList(),
    );
  }
}
