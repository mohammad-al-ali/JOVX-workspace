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

  /// Member sign-in with a family account's credentials: it signs in on the
  /// family member's screen.
  familyAccount,

  /// Family sign-in with credentials that are not a family account's (a card
  /// holder, a partner, staff).
  notAFamilyAccount,

  network,

  /// The user signed out or switched account while the request was in flight.
  sessionChanged,

  unknown,
}

/// Which kind of account a phone sign-in opened. The server decides it from the
/// account's role; the app opens the matching area.
enum SignedInAccount {
  /// A card holder: the member area.
  member,

  /// A partner or a partner's employee: the partner area.
  partner,
}

final class LoginFailure implements Exception {
  const LoginFailure(this.reason, {this.retryAfter});

  final LoginFailureReason reason;

  /// When the server said how long to wait (locked or rate limited).
  final Duration? retryAfter;

  @override
  String toString() => 'LoginFailure(${reason.name})';
}

/// Member and family account sign-in and sign-out against the JOVX API.
abstract interface class MemberAuthRepository {
  /// Signs in with a phone number (or a member number) and a PIN: one request.
  /// A card holder's session is stored as the member session, a partner's or a
  /// partner employee's as the partner session; the answer says which. Any other
  /// account is ended on the server at once. Throws [LoginFailure].
  Future<SignedInAccount> login({required String identifier, required String pin});

  /// Signs a family account in with its phone number and six-digit PIN and stores
  /// its session as the member session. Throws [LoginFailure].
  Future<void> familyLogin({required String phone, required String pin});

  /// Ends the stored member session on the server. Never throws: signing out
  /// locally must work offline.
  Future<void> logout();
}
