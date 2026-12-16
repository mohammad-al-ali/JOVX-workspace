import 'package:flutter/foundation.dart';

import '../domain/card_claim_repository.dart';

enum CardClaimStep { scan, form, recovery, done }

/// State of the activation screen. No session is created: the member signs in
/// afterwards on the sign-in screen.
class CardClaimController extends ChangeNotifier {
  CardClaimController({required CardClaimRepository repository}) : _repository = repository;

  final CardClaimRepository _repository;

  CardClaimStep _step = CardClaimStep.scan;
  bool _busy = false;
  CardClaimProblem? _problem;
  Duration? _retryAfter;
  String _cardCode = '';
  String _recoveryCode = '';

  CardClaimStep get step => _step;
  bool get busy => _busy;
  CardClaimProblem? get problem => _problem;
  Duration? get retryAfter => _retryAfter;

  /// The code the scan found, to prefill the form.
  String get cardCode => _cardCode;

  /// Shown once, and only for an older membership. Empty otherwise.
  String get recoveryCode => _recoveryCode;

  /// A scanned value. True when it is a code the server could know and the
  /// form is next; otherwise the scan goes on and [problem] says why.
  bool onScanned(String raw) {
    if (_busy || _step != CardClaimStep.scan) return false;
    final code = CardClaimRules.cardCode(raw);
    if (code == null) {
      _problem = CardClaimProblem.unreadableCard;
      notifyListeners();
      return false;
    }
    _cardCode = code;
    _problem = null;
    _step = CardClaimStep.form;
    notifyListeners();
    return true;
  }

  void enterCodeManually() {
    if (_busy) return;
    _problem = null;
    _step = CardClaimStep.form;
    notifyListeners();
  }

  void rescan() {
    if (_busy) return;
    _problem = null;
    _cardCode = '';
    _step = CardClaimStep.scan;
    notifyListeners();
  }

  /// Checks the form, then asks the server. Nothing is sent when a check fails.
  Future<void> submit({
    required String cardCode,
    required String phone,
    required String pin,
    required String pinConfirmation,
  }) async {
    if (_busy || _step != CardClaimStep.form) return;
    final invalid = CardClaimRules.validate(
      cardCode: cardCode,
      phone: phone,
      pin: pin,
      pinConfirmation: pinConfirmation,
    );
    if (invalid != null) {
      _problem = invalid;
      _retryAfter = null;
      notifyListeners();
      return;
    }
    _busy = true;
    _problem = null;
    _retryAfter = null;
    notifyListeners();
    try {
      final result = await _repository.claim(
        cardCode: CardClaimRules.cardCode(cardCode)!,
        phone: phone.trim(),
        pin: pin,
      );
      final recovery = result.recoveryCode;
      if (recovery != null && recovery.isNotEmpty) {
        _recoveryCode = recovery;
        _step = CardClaimStep.recovery;
      } else {
        _step = CardClaimStep.done;
      }
    } on CardClaimFailure catch (failure) {
      _problem = failure.problem;
      _retryAfter = failure.retryAfter;
    } on Object {
      _problem = CardClaimProblem.unknown;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// The member confirmed the recovery code is saved; it is forgotten here.
  void recoverySaved() {
    if (_step != CardClaimStep.recovery) return;
    _recoveryCode = '';
    _step = CardClaimStep.done;
    notifyListeners();
  }
}
