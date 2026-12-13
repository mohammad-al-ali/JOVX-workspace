/// A member's renewal request as staff review it (owner decisions 2026-12-13):
/// the server renews the member's own plan once staff record the collection.
enum RenewalRequestStatus { pending, approved, rejected, cancelled, unknown }

enum RenewalPaymentMethod { cash, transfer, other }

class RenewalRequestRow {
  const RenewalRequestRow({
    required this.id,
    required this.status,
    required this.memberNumber,
    required this.memberName,
    required this.memberPhone,
    required this.planName,
    required this.priceAmount,
    required this.currency,
    required this.durationMonths,
    this.previousExpiresAt,
    this.previewExpiresAt,
    this.requestedAt,
    this.reviewedAt,
    this.reviewedByName = '',
    this.reviewNote = '',
    this.newExpiresAt,
    this.paymentMethod,
  });

  final String id;
  final RenewalRequestStatus status;
  final String memberNumber, memberName, memberPhone, planName, currency;
  final int priceAmount, durationMonths;
  final DateTime? previousExpiresAt, previewExpiresAt, requestedAt, reviewedAt, newExpiresAt;
  final String reviewedByName, reviewNote;
  final RenewalPaymentMethod? paymentMethod;
}

class RenewalRequestPage {
  const RenewalRequestPage(this.items, {this.hasMore = false});
  final List<RenewalRequestRow> items;
  final bool hasMore;
}

/// A refused or failed call; [code] is the server's error code.
class RenewalRequestException implements Exception {
  const RenewalRequestException(this.code);
  final String code;
  @override
  String toString() => 'RenewalRequestException($code)';
}

abstract interface class RenewalRequestRepository {
  /// Pending requests come oldest first; reviewed ones newest review first.
  /// [memberNumber] keeps one member's requests.
  Future<RenewalRequestPage> list({
    RenewalRequestStatus status = RenewalRequestStatus.pending,
    String? memberNumber,
    int offset = 0,
  });

  /// Records the collection and renews the member's plan.
  Future<RenewalRequestRow> approve(String id, {required RenewalPaymentMethod method, String reference = ''});

  Future<RenewalRequestRow> reject(String id, {required String note});
}
