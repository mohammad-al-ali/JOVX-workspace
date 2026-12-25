/// Where the system's points are, and how they moved, as the server reports it.
/// Every amount and every classification is the server's answer.
library;

/// Usable now, or not.
enum PointsBucket { active, frozen }

enum PointsHolderKind { partner, member }

enum PointsHolderState { active, partnerStopped, membershipEnded, memberStopped, unknown }

class PointsAmounts {
  final int total;
  final int active;
  final int frozen;

  const PointsAmounts({this.total = 0, this.active = 0, this.frozen = 0});

  /// The part of [bucket], or everything when it is null.
  int of(PointsBucket? bucket) => switch (bucket) {
    null => total,
    PointsBucket.active => active,
    PointsBucket.frozen => frozen,
  };
}

class PointsHolder {
  final PointsHolderKind kind;
  final String id;
  final String name;

  /// A member's number; null for a partner.
  final String? memberNumber;
  final PointsHolderState state;
  final PointsAmounts points;

  const PointsHolder({
    required this.kind,
    required this.id,
    required this.name,
    required this.state,
    required this.points,
    this.memberNumber,
  });
}

class PointsOverview {
  final PointsAmounts all;
  final PointsAmounts partners;
  final PointsAmounts members;

  /// Everyone who holds points now, most points first.
  final List<PointsHolder> holders;

  const PointsOverview({
    required this.all,
    required this.partners,
    required this.members,
    required this.holders,
  });
}

/// What one partner bought, gave to members and got back in a period.
class PartnerMovement {
  final String partnerId;
  final String name;
  final int bought;
  final int granted;
  final int refunded;

  const PartnerMovement({
    required this.partnerId,
    required this.name,
    this.bought = 0,
    this.granted = 0,
    this.refunded = 0,
  });

  bool get moved => bought != 0 || granted != 0 || refunded != 0;
}

/// The partners' movements from [from] to [to], both days included.
class PointsPeriod {
  final DateTime from;
  final DateTime to;
  final int bought;
  final int granted;
  final int refunded;
  final List<PartnerMovement> partners;

  const PointsPeriod({
    required this.from,
    required this.to,
    required this.partners,
    this.bought = 0,
    this.granted = 0,
    this.refunded = 0,
  });
}

enum PointsReportFailure { sessionEnded, forbidden, invalidPeriod, network, unknown }

class PointsReportException implements Exception {
  final PointsReportFailure reason;
  const PointsReportException(this.reason);
}

abstract interface class PointsReportRepository {
  Future<PointsOverview> overview();

  /// Without dates the server answers for the current month up to today.
  Future<PointsPeriod> period({DateTime? from, DateTime? to});
}
