import '../domain/partner_ratings.dart';

/// How one staff action ended. Only [succeeded] deserves a success message;
/// an [ignored] action changed nothing and says nothing.
final class RatingsActionResult {
  const RatingsActionResult._({this.failure, this.ignored = false, this.existing});

  /// The server did what was asked.
  static const done = RatingsActionResult._();

  /// Nothing was sent: the same action is already on its way, or there was nothing to change.
  static const notSent = RatingsActionResult._(ignored: true);

  const RatingsActionResult.failed(PartnerRatingsFailureKind kind) : this._(failure: kind);

  /// The reason to add is already in the list; the server answered that one, unchanged.
  const RatingsActionResult.existed(RatingReason reason) : this._(existing: reason);

  final PartnerRatingsFailureKind? failure;
  final bool ignored;
  final RatingReason? existing;

  bool get succeeded => failure == null && !ignored && existing == null;
}
