import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/family_repository.dart';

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

  Future<void> load({bool refresh = false}) async {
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
        profile = await repository.loadProfile();
      } else {
        overview = await repository.loadOverview();
      }
      wallet = await money ?? wallet;
    } on JovxApiException catch (e) {
      loadError = e.code;
    } catch (_) {
      loadError = 'REQUEST_FAILED';
    } finally {
      loading = false;
      refreshing = false;
      _notify();
    }
  }

  /// Creates an account. A retry of the same form reuses the request id, so a lost
  /// answer does not take a second seat. Returns the failure code, or null on success.
  Future<String?> add({required String name, required String phone, required String pin}) async {
    final form = '$name|$phone|$pin';
    if (_requestForm != form) {
      _requestForm = form;
      _requestId = _newId();
    }
    return _run(() async {
      await repository.create(requestId: _requestId!, name: name, phone: phone, pin: pin);
      _requestForm = null;
      _requestId = null;
    });
  }

  Future<String?> resetPin(String accountId, String pin) =>
      _run(() => repository.resetPin(accountId, pin), reload: false);

  Future<String?> remove(String accountId) => _run(() => repository.remove(accountId));

  Future<String?> _run(Future<void> Function() action, {bool reload = true}) async {
    if (busy) return 'BUSY';
    busy = true;
    _notify();
    try {
      await action();
    } on JovxApiException catch (e) {
      busy = false;
      _notify();
      return e.code;
    } catch (_) {
      busy = false;
      _notify();
      return 'REQUEST_FAILED';
    }
    busy = false;
    if (reload) await load(refresh: true);
    _notify();
    return null;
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
