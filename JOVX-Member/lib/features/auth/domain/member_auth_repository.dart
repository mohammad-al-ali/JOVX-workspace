/// Why a member sign-in did not produce a session.
enum LoginFailureReason {
  /// Unknown identifier or wrong PIN; the server does not say which.
  invalidCredentials,

  /// Too many wrong PINs for this account.
  locked,

  /// Too many attempts from this network.
  rateLimited,

  /// The credentials belong to an account that is not a member (partner, staff).
  notAMember,

  network,

  /// The user signed out or switched account while the request was in flight.
  sessionChanged,

  unknown,
}

final class LoginFailure implements Exception {
  const LoginFailure(this.reason, {this.retryAfter});

  final LoginFailureReason reason;

  /// When the server said how long to wait (locked or rate limited).
  final Duration? retryAfter;

  @override
  String toString() => 'LoginFailure(${reason.name})';
}

/// Member sign-in and sign-out against the JOVX API.
abstract interface class MemberAuthRepository {
  /// Signs in with a phone number or member number and stores the member session.
  /// Throws [LoginFailure].
  Future<void> login({required String identifier, required String pin});

  /// Ends the stored member session on the server. Never throws: signing out
  /// locally must work offline.
  Future<void> logout();
}
