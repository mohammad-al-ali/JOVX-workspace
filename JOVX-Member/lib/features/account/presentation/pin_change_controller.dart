import 'package:flutter/foundation.dart';

import '../domain/member_pin_repository.dart';

/// One PIN form: the change with the current PIN, or the reset with the
/// recovery code. Never keeps what the member typed.
class PinChangeController extends ChangeNotifier {
  PinChangeController(this.repository, {required this.identifier});

  final MemberPinRepository repository;

  /// The member number or phone the recovery code is checked against.
  final String identifier;

  bool busy = false;

  /// Why the last attempt was refused; null before one and after a success.
  PinChangeFailure? failure;
  bool _disposed = false;

  /// True when the server stored the new PIN.
  Future<bool> changePin({required String currentPin, required String newPin}) =>
      _run(() => repository.changePin(currentPin: currentPin, newPin: newPin));

  /// True when the server stored the new PIN.
  Future<bool> resetWithRecoveryCode({required String recoveryCode, required String newPin}) => _run(
        () => repository.resetWithRecoveryCode(
          identifier: identifier,
          recoveryCode: recoveryCode,
          newPin: newPin,
        ),
      );

  Future<bool> _run(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    failure = null;
    _notify();
    try {
      await action();
      return true;
    } on PinChangeException catch (error) {
      failure = error.reason;
      return false;
    } catch (_) {
      failure = PinChangeFailure.unknown;
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
