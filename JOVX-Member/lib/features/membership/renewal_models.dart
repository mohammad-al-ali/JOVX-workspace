/// The card holder's renewal as the server states it (owner decisions
/// 2026-12-13). The server owns every rule; the app only shows it.
enum RenewalRequestStatus { pending, approved, rejected, cancelled, unknown }

class RenewalRequestInfo {
  final String id;
  final RenewalRequestStatus status;
  final int priceAmount;
  final String currency;
  final DateTime? newExpiresAt;
  final String reviewNote;

  const RenewalRequestInfo({
    required this.id,
    required this.status,
    required this.priceAmount,
    required this.currency,
    this.newExpiresAt,
    this.reviewNote = '',
  });

  bool get pending => status == RenewalRequestStatus.pending;
}

/// Renewing the member's own plan: its price and duration today, the end if
/// approved today, and the pending (or latest) request.
class RenewalQuote {
  final String planName;
  final int priceAmount;
  final String currency;
  final int durationMonths;
  final DateTime expiresAt;
  final DateTime previewExpiresAt;
  final bool canRequest;
  final RenewalRequestInfo? request;

  const RenewalQuote({
    required this.planName,
    required this.priceAmount,
    required this.currency,
    required this.durationMonths,
    required this.expiresAt,
    required this.previewExpiresAt,
    required this.canRequest,
    this.request,
  });

  RenewalQuote withRequest(RenewalRequestInfo request) => RenewalQuote(
        planName: planName,
        priceAmount: priceAmount,
        currency: currency,
        durationMonths: durationMonths,
        expiresAt: expiresAt,
        previewExpiresAt: previewExpiresAt,
        canRequest: !request.pending && canRequest,
        request: request,
      );
}
