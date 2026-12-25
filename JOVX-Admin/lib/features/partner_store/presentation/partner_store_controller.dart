import 'package:flutter/foundation.dart';

import '../domain/partner_store.dart';

/// The state of one store's page: the store and the one action that may run
/// at a time. Every rule stays on the server.
class PartnerStoreController extends ChangeNotifier {
  PartnerStoreController(this.repository, this.partnerId, this.storeId);

  final PartnerStoreRepository repository;
  final String partnerId;
  final String storeId;

  ManagedStore? store;
  bool loading = false;
  PartnerStoreFailure? loadFailure;

  bool _busy = false;
  bool _changed = false;
  bool _disposed = false;

  /// An action is running; no second one starts meanwhile.
  bool get busy => _busy;

  /// Something about the store changed since the page was opened.
  bool get changed => _changed;

  Future<void> load() async {
    loading = true;
    loadFailure = null;
    _notify();
    try {
      store = await repository.load(partnerId, storeId);
    } on PartnerStoreException catch (error) {
      loadFailure = error.reason;
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<PartnerStoreFailure?> save(StoreEdit edit) {
    final current = store;
    if (current == null) return Future.value(PartnerStoreFailure.unknown);
    return _act(() => repository.save(partnerId, current, edit));
  }

  Future<PartnerStoreFailure?> setSuspended(bool suspended) =>
      _act(() => repository.setSuspended(partnerId, storeId, suspended: suspended));

  Future<PartnerStoreFailure?> setHours(List<StoreDay> week) =>
      _act(() => repository.setHours(partnerId, storeId, week));

  /// Something outside this controller changed the store (its map point).
  Future<void> refreshAfterEdit() {
    _changed = true;
    return _reload();
  }

  Future<PartnerStoreFailure?> _act(Future<void> Function() action) async {
    if (_busy) return PartnerStoreFailure.unknown;
    _busy = true;
    _notify();
    try {
      await action();
      _changed = true;
      await _reload();
      return null;
    } on PartnerStoreException catch (error) {
      return error.reason;
    } finally {
      _busy = false;
      _notify();
    }
  }

  /// Reads the store again without the full-page spinner; a failure keeps
  /// what is shown.
  Future<void> _reload() async {
    try {
      store = await repository.load(partnerId, storeId);
    } on PartnerStoreException {
      // The action itself succeeded; the next manual refresh shows the result.
    }
    _notify();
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
