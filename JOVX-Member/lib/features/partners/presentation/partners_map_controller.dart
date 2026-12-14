import 'package:flutter/foundation.dart';

import '../domain/partner_directory.dart';
import '../domain/partner_map.dart';

enum PartnersMapStatus { loading, ready, failed }

/// The stores on the partners map and the pin the member picked.
///
/// It either holds stores it was given ([PartnersMapController.fixed], the
/// partner page's own stores) or reads them with [loader] when [load] is
/// called ([PartnersMapController.reading], the whole directory for the
/// partners page's filters). A read still on its way when the controller is
/// disposed (the sheet was closed) or when [load] is called again is dropped.
class PartnersMapController extends ChangeNotifier {
  final Future<DirectoryStoresResult> Function(bool Function() cancelled)?
  _loader;

  PartnersMapStatus status;
  List<DirectoryStore> _stores;

  /// The read stopped at its page cap with stores left on the server.
  bool truncated = false;

  /// The id of the store whose card is open, or null.
  String? selectedId;

  int _turn = 0;
  bool _disposed = false;

  /// Shows [stores] as they are; [load] does nothing.
  PartnersMapController.fixed(List<DirectoryStore> stores)
    : _loader = null,
      _stores = List.unmodifiable(stores),
      status = PartnersMapStatus.ready;

  /// Shows what [loader] reads. It is given a function that says whether its
  /// answer is no longer wanted.
  PartnersMapController.reading(
    Future<DirectoryStoresResult> Function(bool Function() cancelled) loader,
  ) : _loader = loader,
      _stores = const [],
      status = PartnersMapStatus.loading;

  /// Every store, with or without a place on the map.
  List<DirectoryStore> get stores => _stores;

  /// The stores to put a pin on: one pin per store that has coordinates, also
  /// when a partner has several.
  List<DirectoryStore> get located => [
    for (final store in _stores)
      if (store.hasLocation) store,
  ];

  DirectoryStore? get selected {
    final id = selectedId;
    if (id == null) return null;
    for (final store in _stores) {
      if (store.id == id) return store;
    }
    return null;
  }

  /// Reads the stores (again after a failure). The turn tells whether this
  /// call is still the latest when its answer comes.
  Future<void> load() async {
    final loader = _loader;
    if (loader == null) return;
    final turn = ++_turn;
    status = PartnersMapStatus.loading;
    selectedId = null;
    _notify();
    try {
      final result = await loader(() => _disposed || turn != _turn);
      if (_disposed || turn != _turn) return;
      _stores = List.unmodifiable(result.stores);
      truncated = result.truncated;
      status = PartnersMapStatus.ready;
    } catch (_) {
      if (_disposed || turn != _turn) return;
      status = PartnersMapStatus.failed;
    }
    _notify();
  }

  void select(String? id) {
    if (selectedId == id) return;
    selectedId = id;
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
