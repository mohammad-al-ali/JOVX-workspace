import 'package:flutter/foundation.dart';

import '../domain/partner_directory.dart';

enum PartnerDirectoryStatus {
  /// Not asked yet, or asking for the first time.
  idle,
  ready,

  /// The server has no directory; the legacy partner list stays.
  unavailable,

  /// The last attempt failed; the legacy list shows until a retry works.
  failed,
}

/// Loads the whole public directory for the partners page and keeps it until
/// the member's location changes.
class PartnerDirectoryController extends ChangeNotifier {
  /// More pages than this are not loaded (50 stores each).
  static const maxPages = 10;

  final PartnerDirectoryRepository repository;
  PartnerDirectoryController(this.repository);

  PartnerDirectoryStatus status = PartnerDirectoryStatus.idle;
  List<DirectoryStore> stores = const [];
  bool loading = false;

  double? _latitude, _longitude;
  bool _disposed = false;

  bool get ready => status == PartnerDirectoryStatus.ready;

  /// Whether the stores were loaded for this location (null: none).
  bool loadedFor(double? latitude, double? longitude) =>
      status != PartnerDirectoryStatus.idle &&
      _latitude == latitude &&
      _longitude == longitude;

  Future<void> load({double? latitude, double? longitude}) async {
    if (loading || status == PartnerDirectoryStatus.unavailable) return;
    loading = true;
    _latitude = latitude;
    _longitude = longitude;
    _notify();
    try {
      final all = <DirectoryStore>[];
      for (var page = 0; page < maxPages; page++) {
        final answer = await repository.stores(
          latitude: latitude,
          longitude: longitude,
          offset: all.length,
        );
        all.addAll(answer.items);
        if (answer.items.isEmpty || all.length >= answer.total) break;
      }
      stores = List.unmodifiable(all);
      status = PartnerDirectoryStatus.ready;
    } on PartnerDirectoryUnavailable {
      status = PartnerDirectoryStatus.unavailable;
    } catch (_) {
      // The legacy list keeps the page usable; a pull to refresh retries.
      if (status != PartnerDirectoryStatus.ready) {
        status = PartnerDirectoryStatus.failed;
      }
    } finally {
      loading = false;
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
