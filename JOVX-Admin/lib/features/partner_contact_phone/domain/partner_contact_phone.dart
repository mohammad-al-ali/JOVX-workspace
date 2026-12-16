/// Why reading or saving a partner's contact phone failed, in the server's terms.
enum PartnerContactPhoneFailure {
  invalidPhone,
  notFound,
  sessionEnded,
  forbidden,
  network,
  unknown,
}

class PartnerContactPhoneException implements Exception {
  final PartnerContactPhoneFailure reason;
  const PartnerContactPhoneException(this.reason);
}

/// The number customers use to reach a partner on WhatsApp. It is not the
/// partner's login phone. The server validates and normalises it (E.164).
abstract interface class PartnerContactPhoneRepository {
  /// The stored number (E.164), or null while none is set.
  Future<String?> current(String partnerId);

  /// Sets the number as typed (trimmed only); null or blank clears it. Returns
  /// the number the server stored, or null when it was cleared.
  Future<String?> save(String partnerId, String? phone);
}
