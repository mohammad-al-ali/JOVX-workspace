/// The WhatsApp number of the staff member who renews memberships (owner
/// decision 2026-12-13). Only SUPER_ADMIN sets it; the server checks the
/// number and stores it in international form. Without a number the member
/// app hides its renewal button.
abstract interface class RenewalContactRepository {
  /// The stored number (`+9639…`), or null while none is set.
  Future<String?> whatsappPhone();

  /// Saves [phone] as typed, or clears it with null or blank; answers what
  /// the server stored.
  Future<String?> save(String? phone);
}

/// Why the server refused, in its terms.
enum RenewalContactFailure { invalidPhone, forbidden, network, unknown }

final class RenewalContactException implements Exception {
  final RenewalContactFailure reason;
  const RenewalContactException(this.reason);
}
