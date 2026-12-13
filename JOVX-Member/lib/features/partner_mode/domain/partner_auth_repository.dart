/// Why a partner sign-in did not produce a session.
enum PartnerLoginFailureReason {
  /// Unknown phone or wrong PIN; the server does not say which.
  invalidCredentials,

  /// Too many wrong PINs for this account.
  locked,

  /// Too many attempts from this network.
  rateLimited,

  /// The credentials belong to an account that is not a partner or a partner's employee.
  notAPartner,

  network,

  /// The user signed out or switched account while the request was in flight.
  sessionChanged,

  unknown,
}

final class PartnerLoginFailure implements Exception {
  const PartnerLoginFailure(this.reason, {this.retryAfter});

  final PartnerLoginFailureReason reason;

  /// When the server said how long to wait (locked or rate limited).
  final Duration? retryAfter;

  @override
  String toString() => 'PartnerLoginFailure(${reason.name})';
}

/// Partner and partner-employee sign-in and sign-out against the JOVX API.
abstract interface class PartnerAuthRepository {
  /// Signs in with the phone number and six-digit PIN and stores the partner
  /// session. Throws [PartnerLoginFailure].
  Future<void> login({required String phone, required String pin});

  /// Ends the stored partner session on the server and removes it from the
  /// device. Never throws: signing out locally must work offline.
  Future<void> logout();
}
