import '../../../core/validation/jovx_field_rules.dart';

/// Why a card activation did not happen. The server's answers and the checks
/// the form makes before asking it.
enum CardClaimProblem {
  // Checked on the phone, before any request (the server checks again).
  unreadableCard,
  phoneMissing,
  phoneInvalid,
  pinFormat,
  pinMismatch,

  /// The server does not know this card, or it belongs to no member yet.
  unknownCard,

  // The server's answers (`POST /api/v1/member/claim`).
  /// 400 CARD_CLAIM_REJECTED: the phone is not the one the seller registered for
  /// this card. (The server says the same for an unknown card, but the form only
  /// opens for a card it has just recognised.)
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

/// What the server knows about a scanned card. It decides the next screen.
enum CardState {
  /// Never activated: the phone, then the first PIN twice.
  fresh,

  /// It has a PIN: only that is asked.
  activated,

  /// It cannot sign in; the phone number still can.
  suspended,

  /// Not a card of a member.
  unknown,
}

/// Setting the first PIN with the physical card. The member is not signed in
/// by it: no session is created or stored.
abstract interface class CardClaimRepository {
  /// Asks the server about a scanned card. Nothing about its holder is revealed.
  /// Throws [CardClaimFailure].
  Future<CardState> state({required String cardCode});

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

  static bool isPin(String pin) => _pin.hasMatch(pin);

  /// The first thing wrong with the form, or null when it can be sent.
  static CardClaimProblem? validate({
    required String phone,
    required String pin,
    required String pinConfirmation,
  }) {
    if (phone.trim().isEmpty) return CardClaimProblem.phoneMissing;
    if (!JovxFieldRules.isPhone(phone)) return CardClaimProblem.phoneInvalid;
    if (!isPin(pin)) return CardClaimProblem.pinFormat;
    if (JovxFieldRules.isWeakPin(pin)) return CardClaimProblem.weakPin;
    if (pin != pinConfirmation) return CardClaimProblem.pinMismatch;
    return null;
  }
}
