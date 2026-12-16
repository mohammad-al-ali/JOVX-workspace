/// Why a card activation did not happen. The server's answers and the checks
/// the form makes before asking it.
enum CardClaimProblem {
  // Checked on the phone, before any request (the server checks again).
  unreadableCard,
  phoneMissing,
  pinFormat,
  pinMismatch,

  // The server's answers (`POST /api/v1/member/claim`).
  /// 400 CARD_CLAIM_REJECTED: one answer for an unknown card and a phone that
  /// does not match, so the screen can never say which one was wrong.
  rejected,

  /// 400 INVALID_REQUEST.
  invalidRequest,

  /// 400 PIN_TOO_WEAK.
  weakPin,

  /// 409 CARD_SUSPENDED.
  suspended,

  /// 409 ACCOUNT_ALREADY_CLAIMED.
  alreadyClaimed,

  /// 413 REQUEST_TOO_LARGE.
  tooLarge,

  /// 429 RATE_LIMITED.
  rateLimited,

  network,
  unknown,
}

final class CardClaimFailure implements Exception {
  const CardClaimFailure(this.problem, {this.retryAfter});

  final CardClaimProblem problem;

  /// When the server said how long to wait (rate limited).
  final Duration? retryAfter;

  @override
  String toString() => 'CardClaimFailure(${problem.name})';
}

final class CardClaimResult {
  const CardClaimResult({this.recoveryCode});

  /// Only for a membership sold before cards carried a printed recovery code:
  /// its first code, shown once. Null for every other card.
  final String? recoveryCode;
}

/// Setting the first PIN with the physical card. The member is not signed in
/// by it: no session is created or stored.
abstract interface class CardClaimRepository {
  /// Throws [CardClaimFailure].
  Future<CardClaimResult> claim({required String cardCode, required String phone, required String pin});
}

/// What the form checks before it asks. For the member's convenience only: the
/// server decides everything again.
abstract final class CardClaimRules {
  /// The shapes the server accepts for a card code (`Terms.cardCode`): kept as
  /// printed, so the case is never changed, and only trimmed.
  static final RegExp _cardCode = RegExp(r'^[A-Za-z0-9._+/=-]{4,128}$');
  static final RegExp _pin = RegExp(r'^[0-9]{6}$');

  /// The card code to send for what was scanned or typed, or null when it is
  /// not a code the server could know.
  static String? cardCode(String? raw) {
    final value = raw?.trim() ?? '';
    return _cardCode.hasMatch(value) ? value : null;
  }

  /// The first thing wrong with the form, or null when it can be sent.
  static CardClaimProblem? validate({
    required String cardCode,
    required String phone,
    required String pin,
    required String pinConfirmation,
  }) {
    if (CardClaimRules.cardCode(cardCode) == null) return CardClaimProblem.unreadableCard;
    if (phone.trim().isEmpty) return CardClaimProblem.phoneMissing;
    if (!_pin.hasMatch(pin)) return CardClaimProblem.pinFormat;
    if (pin != pinConfirmation) return CardClaimProblem.pinMismatch;
    return null;
  }
}
