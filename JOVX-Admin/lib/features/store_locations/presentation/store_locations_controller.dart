import 'package:flutter/foundation.dart';

import '../domain/store_locations.dart';

/// One partner's stores and their map points.
class StoreLocationsController extends ChangeNotifier {
  final StoreLocationRepository repository;
  final String partnerId;
  StoreLocationsController(this.repository, this.partnerId);

  List<PartnerStore> stores = const [];
  bool loading = false;
  bool failed = false;

  /// The store being saved, if any; one save at a time.
  String? saving;
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    failed = false;
    _notify();
    try {
      stores = List.unmodifiable(await repository.stores(partnerId));
    } catch (_) {
      failed = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Saves the point; returns the refusal, or null.
  Future<StoreLocationFailure?> setLocation(
    PartnerStore store,
    double latitude,
    double longitude,
  ) async {
    if (saving != null) return null;
    saving = store.id;
    _notify();
    try {
      final saved = await repository.setLocation(
        partnerId,
        store,
        latitude,
        longitude,
      );
      stores = List.unmodifiable([
        for (final each in stores) each.id == saved.id ? saved : each,
      ]);
      return null;
    } on StoreLocationException catch (error) {
      return error.reason;
    } catch (_) {
      return StoreLocationFailure.unknown;
    } finally {
      saving = null;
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
