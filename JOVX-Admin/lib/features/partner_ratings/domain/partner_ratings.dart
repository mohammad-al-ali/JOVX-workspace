/// Whether members can see a rating. Staff hide and restore; a rating is never edited or deleted.
enum PartnerRatingStatus { visible, hidden }

/// One member's rating of one partner, as staff see it.
final class PartnerRating {
  const PartnerRating({
    required this.id,
    required this.partnerId,
    required this.partnerName,
    required this.memberName,
    required this.stars,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.reasonLabel,
    this.hiddenReason,
    this.hiddenAt,
  });

  final String id;
  final String partnerId;
  final String partnerName;
  final String memberName;

  /// 1..5.
  final int stars;

  /// The preset reason the member picked. Present only on ratings of three stars or fewer.
  final String? reasonLabel;
  final PartnerRatingStatus status;

  /// Why staff hid it. Present only while hidden.
  final String? hiddenReason;
  final DateTime? hiddenAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isHidden => status == PartnerRatingStatus.hidden;

  /// The same rating after staff hid it with [reason].
  PartnerRating hiddenWith(String reason, DateTime at) => PartnerRating(
        id: id,
        partnerId: partnerId,
        partnerName: partnerName,
        memberName: memberName,
        stars: stars,
        reasonLabel: reasonLabel,
        status: PartnerRatingStatus.hidden,
        hiddenReason: reason,
        hiddenAt: at,
        createdAt: createdAt,
        updatedAt: at,
      );

  /// The same rating after staff made it public again.
  PartnerRating restored(DateTime at) => PartnerRating(
        id: id,
        partnerId: partnerId,
        partnerName: partnerName,
        memberName: memberName,
        stars: stars,
        reasonLabel: reasonLabel,
        status: PartnerRatingStatus.visible,
        createdAt: createdAt,
        updatedAt: at,
      );
}

/// A preset reason members choose from when they rate three stars or fewer.
/// Reasons are deactivated, never deleted.
final class RatingReason {
  const RatingReason({
    required this.id,
    required this.label,
    required this.active,
    required this.sortOrder,
  });

  final String id;
  final String label;
  final bool active;
  final int sortOrder;
}

enum PartnerRatingsFailureKind {
  /// No answer from the server (offline, timeout).
  network,

  /// The session ended; the user must sign in again.
  unauthenticated,
  forbidden,
  ratingNotFound,

  /// Hiding needs a written reason.
  reasonRequired,
  unknownReason,

  /// The server rejected the input.
  invalid,

  /// The record changed meanwhile (already hidden, already restored, duplicate label).
  conflict,
  unknown,
}

/// Why a ratings operation failed. The server decides; the app only words it.
final class PartnerRatingsFailure implements Exception {
  const PartnerRatingsFailure(this.kind);

  /// From the server's error [code] and the HTTP [status] (0 when no response was received).
  factory PartnerRatingsFailure.fromCode(String code, {int status = -1}) => PartnerRatingsFailure(switch (code) {
        'RATING_NOT_FOUND' => PartnerRatingsFailureKind.ratingNotFound,
        'REASON_REQUIRED' => PartnerRatingsFailureKind.reasonRequired,
        'UNKNOWN_REASON' => PartnerRatingsFailureKind.unknownReason,
        'INVALID' => PartnerRatingsFailureKind.invalid,
        'FORBIDDEN' => PartnerRatingsFailureKind.forbidden,
        'CONFLICT' => PartnerRatingsFailureKind.conflict,
        'NETWORK_UNAVAILABLE' || 'NETWORK_TIMEOUT' || 'REQUEST_CANCELLED' => PartnerRatingsFailureKind.network,
        _ => switch (status) {
            0 => PartnerRatingsFailureKind.network,
            401 => PartnerRatingsFailureKind.unauthenticated,
            403 => PartnerRatingsFailureKind.forbidden,
            409 => PartnerRatingsFailureKind.conflict,
            _ => PartnerRatingsFailureKind.unknown,
          },
      });

  final PartnerRatingsFailureKind kind;

  @override
  String toString() => 'PartnerRatingsFailure(${kind.name})';
}

/// Staff moderation of partner ratings and management of the preset reasons.
/// Every method throws [PartnerRatingsFailure].
abstract interface class AdminPartnerRatingsRepository {
  /// One page of ratings in the server's order.
  /// [partnerId] narrows to one partner; [status] `null` means all.
  Future<List<PartnerRating>> listRatings({
    String? partnerId,
    PartnerRatingStatus? status,
    required int offset,
    required int limit,
  });

  /// Hides a rating from members. [reason] is required by the server.
  Future<void> hideRating(String id, {required String reason});

  /// Makes a hidden rating public again.
  Future<void> restoreRating(String id);

  /// Every reason, active or not.
  Future<List<RatingReason>> listReasons();

  Future<void> createReason({required String label});

  /// Replaces the reason's label, active flag and position.
  Future<void> updateReason(String id, {required String label, required bool active, required int sortOrder});
}
