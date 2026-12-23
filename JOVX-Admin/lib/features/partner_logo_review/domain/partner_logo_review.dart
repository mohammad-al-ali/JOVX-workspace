/// One store logo waiting for administration.
class PendingLogo {
  final String partnerId;
  final String storeId;
  final String storeName;
  final String ownerName;

  /// The new picture, not public until approved.
  final String pendingLogoUrl;

  /// The logo members see now; null when the store has none yet.
  final String? currentLogoUrl;

  const PendingLogo({
    required this.partnerId,
    required this.storeId,
    required this.storeName,
    this.ownerName = '',
    required this.pendingLogoUrl,
    this.currentLogoUrl,
  });

  String get key => '$partnerId/$storeId';
}

/// Why reading or deciding on a logo failed, in the server's terms.
enum LogoReviewFailure { notPending, notFound, invalidReason, sessionEnded, forbidden, network, unknown }

class LogoReviewException implements Exception {
  final LogoReviewFailure reason;
  const LogoReviewException(this.reason);
}

/// The longest refusal reason the server accepts.
const logoRejectionReasonMax = 300;

abstract interface class LogoReviewRepository {
  /// The logos waiting for administration, one entry per store.
  Future<List<PendingLogo>> pending();

  /// Makes the waiting logo public. Repeating it is harmless.
  Future<void> approve(String partnerId, String storeId);

  /// Refuses the waiting logo with [reason] (required, at most [logoRejectionReasonMax]);
  /// the partner is told. The approved logo, if any, stays public.
  Future<void> reject(String partnerId, String storeId, String reason);
}
