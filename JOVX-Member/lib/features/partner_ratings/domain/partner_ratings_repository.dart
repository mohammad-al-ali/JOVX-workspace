/// A preset reason a member picks for a low rating. The list comes from the server.
final class RatingReason {
  const RatingReason({required this.id, required this.label});

  final String id;
  final String label;
}

/// One public rating of a partner.
final class PartnerRatingItem {
  const PartnerRatingItem({
    required this.memberName,
    required this.stars,
    required this.updatedAt,
    this.reasonLabel,
  });

  final String memberName;
  final int stars;

  /// Null when the member gave no reason.
  final String? reasonLabel;
  final DateTime updatedAt;
}

/// The totals of a partner's public ratings.
final class PartnerRatingSummary {
  const PartnerRatingSummary({required this.average, required this.count, this.distribution = const {}});

  static const empty = PartnerRatingSummary(average: null, count: 0);

  /// Null while nobody has rated the partner.
  final double? average;
  final int count;

  /// How many ratings each star value (1 to 5) has.
  final Map<int, int> distribution;

  int countFor(int stars) => distribution[stars] ?? 0;
}

/// The totals together with one page of the ratings behind them.
final class PartnerRatingsPage {
  const PartnerRatingsPage({required this.summary, required this.items});

  final PartnerRatingSummary summary;
  final List<PartnerRatingItem> items;
}

/// The signed-in member's own rating of a partner.
final class MyPartnerRating {
  const MyPartnerRating({
    required this.stars,
    required this.updatedAt,
    this.reasonId,
    this.reasonLabel,
    this.hidden = false,
  });

  final int stars;
  final String? reasonId;
  final String? reasonLabel;

  /// The administration hid this rating from the public list.
  final bool hidden;
  final DateTime updatedAt;
}

/// Whether the server asks for a reason with this many stars: required for
/// three or fewer, optional above. The server decides; the form only mirrors
/// it to enable its button.
bool ratingNeedsReason(int stars) => stars >= 1 && stars <= 3;

/// Whether the form is complete enough to send.
bool ratingIsComplete(int stars, String? reasonId) =>
    stars >= 1 && stars <= 5 && (!ratingNeedsReason(stars) || (reasonId != null && reasonId.isNotEmpty));

abstract interface class PartnerRatingsRepository {
  /// The partner's totals and the ratings from [offset], newest first as the server orders them.
  Future<PartnerRatingsPage> loadRatings(String partnerId, {int offset = 0, int limit = 20});

  /// The reasons a member can pick for a low rating.
  Future<List<RatingReason>> loadReasons();

  /// The signed-in member's rating of the partner, or null when there is none.
  Future<MyPartnerRating?> loadMine(String partnerId);

  /// Creates or replaces the signed-in member's rating. [reasonId] is sent as
  /// given: required by the server for three stars or fewer, optional above.
  Future<MyPartnerRating> saveMine(String partnerId, {required int stars, String? reasonId});
}
