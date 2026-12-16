/// The partner's own contact phone: the number members open on WhatsApp.
///
/// Only the partner owner may read or change it. The server alone decides what
/// a typed number means (local Syrian numbers, country codes), so callers pass
/// the text as typed, trimmed, and show what comes back.
abstract interface class PartnerContactPhoneRepository {
  /// The stored number (E.164), or null while the partner has none. Fails with
  /// a `JovxApiException`: `AUTH_REQUIRED` without a session, status 403 for an
  /// account that is not the owner, `NETWORK_ERROR`.
  Future<String?> load();

  /// Sets the number, or clears it when [phone] is null or blank. Returns what
  /// the server stored (null after a clear). Fails like [load], and with
  /// `INVALID_PHONE_NUMBER` (status 400) for a number the server refuses.
  Future<String?> save(String? phone);
}
