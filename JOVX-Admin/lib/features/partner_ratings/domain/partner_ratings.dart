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

  /// Missing when the server no longer knows the name; the UI shows a placeholder.
  final String? partnerName;
  final String? memberName;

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
}

/// One page of the moderation list.
final class PartnerRatingsPage {
  const PartnerRatingsPage({required this.items, required this.total});

  final List<PartnerRating> items;

  /// How many ratings match the filter on the server, over all pages.
  final int total;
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

  /// The preset reason being changed does not exist.
  reasonNotFound,

  /// Another preset reason already has this label.
  reasonLabelTaken,

  /// The server rejected the input.
  invalid,

  /// The record changed meanwhile.
  conflict,

  /// A reorder was refused because the reasons on screen were no longer the server's.
  /// Never sent by the server: the reasons controller reports it once it has refreshed the list.
  reasonsChanged,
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
        'REASON_NOT_FOUND' => PartnerRatingsFailureKind.reasonNotFound,
        'REASON_LABEL_TAKEN' => PartnerRatingsFailureKind.reasonLabelTaken,
        'INVALID' || 'INVALID_REQUEST' || 'INVALID_QUERY' => PartnerRatingsFailureKind.invalid,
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
  /// One page of ratings in the server's order (newest change first), with the total.
  /// [partnerId] narrows to one partner; [status] `null` means all. [limit] is at most 50.
  Future<PartnerRatingsPage> listRatings({
    String? partnerId,
    PartnerRatingStatus? status,
    required int offset,
    required int limit,
  });

  /// Hides a rating from members and returns it as the server has it now.
  /// [reason] is required by the server.
  Future<PartnerRating> hideRating(String id, {required String reason});

  /// Makes a hidden rating public again and returns it as the server has it now.
  Future<PartnerRating> restoreRating(String id);

  /// Every reason, active or not.
  Future<List<RatingReason>> listReasons();

  /// Adds a reason at the end and returns it. A label that already exists adds nothing:
  /// the existing reason is returned unchanged, switched off or not.
  Future<RatingReason> createReason({required String label});

  /// Replaces the reason's label, active flag and position; returns it as the server has it now.
  Future<RatingReason> updateReason(
    String id, {
    required String label,
    required bool active,
    required int sortOrder,
  });

  /// Puts the reasons in the order of [ids], in one step, and returns them in the new order.
  /// [ids] holds every reason id exactly once.
  Future<List<RatingReason>> reorderReasons(List<String> ids);
}
