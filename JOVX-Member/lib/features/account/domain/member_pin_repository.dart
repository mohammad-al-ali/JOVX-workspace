import '../../../core/validation/jovx_field_rules.dart';

/// Why the server refused a PIN change or a forgotten-PIN reset.
enum PinChangeFailure {
  currentPinIncorrect,
  pinUnchanged,
  invalidPin,
  invalidRecovery,
  locked,
  rateLimited,
  busy,
  sessionEnded,
  network,
  unknown,
}

class PinChangeException implements Exception {
  final PinChangeFailure reason;
  const PinChangeException(this.reason);
}

/// The member's own PIN. Both calls end every session of the account on the
/// server, this device's included: the member signs in again afterwards.
abstract interface class MemberPinRepository {
  /// Replaces the PIN after the server checked [currentPin].
  /// Throws [PinChangeException].
  Future<void> changePin({required String currentPin, required String newPin});

  /// Replaces a forgotten PIN with the recovery code that came with the card.
  /// [identifier] is the member number or phone. The code stays valid.
  /// Throws [PinChangeException].
  Future<void> resetWithRecoveryCode({
    required String identifier,
    required String recoveryCode,
    required String newPin,
  });
}

/// What is wrong with a new PIN as typed, before anything is sent.
enum NewPinProblem { notSixDigits, tooWeak, mismatch, sameAsCurrent }

/// Early feedback for the form only: the server decides what a valid PIN is.
NewPinProblem? checkNewPin(String pin, String confirm, {String? currentPin}) {
  if (!JovxFieldRules.isPin(pin)) return NewPinProblem.notSixDigits;
  if (JovxFieldRules.isWeakPin(pin)) return NewPinProblem.tooWeak;
  if (pin != confirm) return NewPinProblem.mismatch;
  if (currentPin != null && currentPin == pin) return NewPinProblem.sameAsCurrent;
  return null;
}
