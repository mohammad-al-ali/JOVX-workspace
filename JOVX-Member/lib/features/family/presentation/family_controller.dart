import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/family_repository.dart';

/// What [FamilyController.add] ended with: the account the server created, or
/// the code of its refusal.
final class FamilyAddResult {
  const FamilyAddResult.created(FamilyAccount this.account) : code = null;
  const FamilyAddResult.failed(String this.code) : account = null;

  final FamilyAccount? account;
  final String? code;
}

/// State of the family screen. The card holder gets the accounts and the
/// household wallet; a family account gets its own page and the same wallet.
class FamilyController extends ChangeNotifier {
  FamilyController({required this.repository, required this.isFamilyAccount, Random? random})
      : _random = random ?? Random.secure();

  final FamilyRepository repository;
  final bool isFamilyAccount;
  final Random _random;

  bool loading = true;
  bool refreshing = false;

  /// Server code of the last failed load; null when it worked.
  String? loadError;
  bool busy = false;

  FamilyOverview? overview;
  FamilyProfile? profile;
  FamilyWallet? wallet;

  String? _requestId;
  String? _requestForm;
  bool _disposed = false;

  /// Grows with every load and every change, so an older answer never
  /// overwrites what a newer one put on the screen.
  int _turn = 0;

  /// The last load started: only it clears the loading flags.
  int _loads = 0;

  Future<void> load({bool refresh = false}) async {
    final turn = ++_turn;
    final mine = ++_loads;
    if (refresh) {
      refreshing = true;
    } else {
      loading = true;
    }
    loadError = null;
    _notify();
    try {
      final money = repository.loadWallet().then<FamilyWallet?>((w) => w).catchError((_) => null);
      if (isFamilyAccount) {
        final fresh = await repository.loadProfile();
        if (turn == _turn) profile = fresh;
      } else {
        final fresh = await repository.loadOverview();
        if (turn == _turn) overview = fresh;
      }
      final balance = await money;
      if (turn == _turn) wallet = balance ?? wallet;
    } on JovxApiException catch (e) {
      if (turn == _turn) loadError = e.code;
    } catch (_) {
      if (turn == _turn) loadError = 'REQUEST_FAILED';
    } finally {
      if (mine == _loads) {
        loading = false;
        refreshing = false;
        _notify();
      }
    }
  }

  /// Creates an account. A retry of the same form reuses the request id, so a lost
  /// answer does not take a second seat. The new account is on the list as soon as
  /// the server answers; nothing waits for a reload.
  Future<FamilyAddResult> add({required String name, required String phone, required String pin}) async {
    final form = '$name|$phone|$pin';
    if (_requestForm != form) {
      _requestForm = form;
      _requestId = _newId();
    }
    FamilyAccount? created;
    final code = await _run(() async {
      final account = await repository.create(requestId: _requestId!, name: name, phone: phone, pin: pin);
      created = account;
      _forgetRequest();
      final o = overview;
      if (o != null && !o.accounts.any((a) => a.id == account.id)) {
        overview = FamilyOverview(slots: o.slots, used: o.used + 1, accounts: [...o.accounts, account]);
      }
    });
    // The server will not take this id again for another form.
    if (code == 'REQUEST_ID_REUSED') _forgetRequest();
    return created != null ? FamilyAddResult.created(created!) : FamilyAddResult.failed(code ?? 'REQUEST_FAILED');
  }

  Future<String?> resetPin(String accountId, String pin) =>
      _run(() => repository.resetPin(accountId, pin), sync: false);

  /// Removes an account; its row and its seat leave the screen with the server's answer.
  Future<String?> remove(String accountId) => _run(() async {
        await repository.remove(accountId);
        final o = overview;
        if (o == null) return;
        final rest = [
          for (final a in o.accounts)
            if (a.id != accountId) a,
        ];
        if (rest.length == o.accounts.length) return;
        overview = FamilyOverview(slots: o.slots, used: max(0, o.used - 1), accounts: rest);
      });

  Future<String?> _run(Future<void> Function() action, {bool sync = true}) async {
    if (busy) return 'BUSY';
    busy = true;
    _turn++;
    _notify();
    String? code;
    try {
      await action();
    } on JovxApiException catch (e) {
      code = e.code;
    } catch (_) {
      code = 'REQUEST_FAILED';
    }
    busy = false;
    _notify();
    if (code == null && sync) unawaited(_sync());
    return code;
  }

  /// Brings the seats and the wallet in line with the server after a change the
  /// screen already shows. A failure keeps what is shown.
  Future<void> _sync() async {
    final turn = ++_turn;
    try {
      final money = repository.loadWallet().then<FamilyWallet?>((w) => w).catchError((_) => null);
      final fresh = await repository.loadOverview();
      final balance = await money;
      if (_disposed || turn != _turn) return;
      overview = fresh;
      wallet = balance ?? wallet;
      _notify();
    } catch (_) {
      // The local change stands until the next load.
    }
  }

  void _forgetRequest() {
    _requestForm = null;
    _requestId = null;
  }

  String _newId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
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
