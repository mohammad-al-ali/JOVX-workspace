import 'package:flutter/foundation.dart';

import '../domain/card_claim_repository.dart';
import '../domain/card_memory.dart';

enum CardClaimStep {
  scan,

  /// The code is typed instead of scanned.
  typeCode,

  /// The phone, or else the server, is asked about the card.
  checking,

  /// The card has a PIN: only that is asked.
  pin,

  /// First time: the phone, then a new PIN twice.
  form,

  /// The recovery code of an older membership, shown once.
  recovery,

  /// The card cannot go on; [CardClaimController.problem] says why.
  stopped,
}

/// Steps of signing in with the printed card. A card this phone knows goes straight
/// to its PIN; for any other the server says after the scan whether it has one. Activating it creates no session (owner decision
/// 2026-12-17), so it ends on the PIN step and never asks for a second scan.
class CardClaimController extends ChangeNotifier {
  CardClaimController({required CardClaimRepository repository, required CardMemory memory})
    : _repository = repository,
      _memory = memory;

  final CardClaimRepository _repository;
  final CardMemory _memory;

  CardClaimStep _step = CardClaimStep.scan;
  bool _busy = false;
  bool _typed = false;
  bool _justActivated = false;
  bool _disposed = false;
  CardClaimProblem? _problem;
  Duration? _retryAfter;
  String _cardCode = '';
  String _recoveryCode = '';

  CardClaimStep get step => _step;
  bool get busy => _busy;
  CardClaimProblem? get problem => _problem;
  Duration? get retryAfter => _retryAfter;

  /// The card being signed in with.
  String get cardCode => _cardCode;

  /// The PIN was chosen a moment ago, on this screen.
  bool get justActivated => _justActivated;

  /// Shown once, and only for an older membership. Empty otherwise.
  String get recoveryCode => _recoveryCode;

  /// The same card may get another answer: nothing was wrong with it.
  bool get canRetry => switch (_problem) {
    CardClaimProblem.suspended || CardClaimProblem.unknownCard => false,
    _ => true,
  };

  /// A scanned value. True when it is a code the server could know and is being
  /// asked about; otherwise the scan goes on and [problem] says why.
  bool onScanned(String raw) {
    if (_busy || _step != CardClaimStep.scan) return false;
    return _take(raw, typed: false);
  }

  void enterCodeManually() {
    if (_busy) return;
    _go(CardClaimStep.typeCode);
  }

  void submitCode(String raw) {
    if (_busy || _step != CardClaimStep.typeCode) return;
    _take(raw, typed: true);
  }

  /// Asks about the same card again, after a failed request.
  void retry() {
    if (_busy || _step != CardClaimStep.stopped) return;
    _check();
  }

  /// Another card, or the same one read again: back to where its code came from.
  void again() {
    if (_busy) return;
    _justActivated = false;
    _go(_typed ? CardClaimStep.typeCode : CardClaimStep.scan);
  }

  void rescan() {
    if (_busy) return;
    _cardCode = '';
    _justActivated = false;
    _go(CardClaimStep.scan);
  }

  bool _take(String raw, {required bool typed}) {
    final code = CardClaimRules.cardCode(raw);
    if (code == null) {
      _go(_step, problem: CardClaimProblem.unreadableCard);
      return false;
    }
    _cardCode = code;
    _typed = typed;
    _check();
    return true;
  }

  Future<void> _check() async {
    _busy = true;
    _go(CardClaimStep.checking);
    CardClaimProblem? problem;
    Duration? wait;
    var next = CardClaimStep.stopped;
    try {
      final known = await _memory.knows(_cardCode);
      switch (known ? CardState.activated : await _repository.state(cardCode: _cardCode)) {
        case CardState.activated:
          next = CardClaimStep.pin;
        case CardState.fresh:
          next = CardClaimStep.form;
        case CardState.suspended:
          problem = CardClaimProblem.suspended;
        case CardState.unknown:
          problem = CardClaimProblem.unknownCard;
      }
    } on CardClaimFailure catch (failure) {
      problem = failure.problem;
      wait = failure.retryAfter;
    } on Object {
      problem = CardClaimProblem.unknown;
    }
    _busy = false;
    _go(next, problem: problem, retryAfter: wait);
  }

  /// Checks the form, then asks the server, which compares the phone with the one
  /// registered for the card. Nothing is sent when a check here fails.
  Future<void> submit({required String phone, required String pin, required String pinConfirmation}) async {
    if (_busy || _step != CardClaimStep.form) return;
    final invalid = CardClaimRules.validate(phone: phone, pin: pin, pinConfirmation: pinConfirmation);
    if (invalid != null) {
      _go(CardClaimStep.form, problem: invalid);
      return;
    }
    _busy = true;
    _go(CardClaimStep.form);
    CardClaimProblem? problem;
    Duration? wait;
    var next = CardClaimStep.form;
    try {
      final result = await _repository.claim(cardCode: _cardCode, phone: phone.trim(), pin: pin);
      final recovery = result.recoveryCode;
      _justActivated = true;
      await _memory.remember(_cardCode);
      if (recovery != null && recovery.isNotEmpty) {
        _recoveryCode = recovery;
        next = CardClaimStep.recovery;
      } else {
        next = CardClaimStep.pin;
      }
    } on CardClaimFailure catch (failure) {
      // Activated since the scan, or by a request whose answer was lost: it has a PIN now.
      if (failure.problem == CardClaimProblem.alreadyClaimed) {
        next = CardClaimStep.pin;
      } else {
        problem = failure.problem;
        wait = failure.retryAfter;
      }
    } on Object {
      problem = CardClaimProblem.unknown;
    }
    _busy = false;
    _go(next, problem: problem, retryAfter: wait);
  }

  /// What the PIN sent for this card was answered. A refusal says nothing about why,
  /// so the phone stops trusting its own note and the next scan asks the server.
  Future<void> signInAnswered({required bool signedIn}) =>
      signedIn ? _memory.remember(_cardCode) : _memory.forget(_cardCode);

  /// The member confirmed the recovery code is saved; it is forgotten here.
  void recoverySaved() {
    if (_step != CardClaimStep.recovery) return;
    _recoveryCode = '';
    _go(CardClaimStep.pin);
  }

  void _go(CardClaimStep step, {CardClaimProblem? problem, Duration? retryAfter}) {
    if (_disposed) return;
    _step = step;
    _problem = problem;
    _retryAfter = retryAfter;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
