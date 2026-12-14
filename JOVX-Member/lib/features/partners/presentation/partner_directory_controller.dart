import 'dart:async';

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

/// The partners page data: the whole public directory (kept until the member's
/// location changes), the store categories, and the list for the member's
/// search and filters, which the server applies.
class PartnerDirectoryController extends ChangeNotifier {
  /// More pages than this are not loaded (50 stores each).
  static const maxPages = 10;

  final PartnerDirectoryRepository repository;
  PartnerDirectoryController(this.repository);

  PartnerDirectoryStatus status = PartnerDirectoryStatus.idle;

  /// The whole directory, in the server's recommended order.
  List<DirectoryStore> stores = const [];
  bool loading = false;

  /// Visible categories in administration's order; empty until they come, or
  /// when the server has none.
  List<StoreCategory> categories = const [];

  /// What the member asked for.
  DirectoryFilters filters = const DirectoryFilters();

  /// The server's answer for [filters] when they are not the default; null
  /// while it is awaited, after a failure, or with the default filters.
  List<DirectoryStore>? results;
  bool resultsLoading = false;

  /// The last request for [filters] failed.
  bool resultsFailed = false;

  double? _latitude, _longitude;
  bool _disposed = false;
  int _turn = 0;
  bool _categoriesAsked = false;

  bool get ready => status == PartnerDirectoryStatus.ready;

  /// The stores to show: the whole directory with the default filters,
  /// otherwise the server's answer (null while awaited or failed).
  List<DirectoryStore>? get shown => filters.isDefault ? stores : results;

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
    if (!_categoriesAsked) {
      _categoriesAsked = true;
      // Independent of the stores: the page works without chips.
      unawaited(loadCategories());
    }
    try {
      stores = List.unmodifiable(await _all(const DirectoryFilters()));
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
    // Filters chosen before the list came, or for another location.
    if (ready && !filters.isDefault) await apply(filters);
  }

  Future<void> loadCategories() async {
    try {
      categories = List.unmodifiable(await repository.categories());
    } catch (_) {
      // No chips; asked again on the next refresh.
      _categoriesAsked = false;
    }
    _notify();
  }

  /// Asks the server for the stores matching [next]. Only the answer to the
  /// latest call is kept. The default filters show the whole directory.
  Future<void> apply(DirectoryFilters next) async {
    var text = next.text.trim();
    if (text.length > PartnerDirectoryRepository.maxQueryLength) {
      text = text.substring(0, PartnerDirectoryRepository.maxQueryLength);
    }
    final wanted = next.copyWith(text: text);
    final turn = ++_turn;
    final changed = wanted != filters;
    filters = wanted;
    resultsFailed = false;
    if (wanted.isDefault) {
      results = null;
      resultsLoading = false;
      _notify();
      return;
    }
    resultsLoading = true;
    if (changed) results = null;
    _notify();
    try {
      final found = await _all(wanted);
      if (turn != _turn) return;
      results = List.unmodifiable(found);
    } catch (_) {
      if (turn != _turn) return;
      results = null;
      resultsFailed = true;
    } finally {
      if (turn == _turn) {
        resultsLoading = false;
        _notify();
      }
    }
  }

  /// A partner stopped being a favourite while the list of favourites is shown:
  /// its stores leave the list, as the server's list would no longer have
  /// them. Nothing is asked again, so the list does not jump while the member
  /// looks at it; the next request brings the server's own.
  void leaveFavourites(String springPartnerId) {
    final shown = results;
    if (!filters.favouritesOnly || shown == null) return;
    final kept = [
      for (final store in shown)
        if (store.partnerId != springPartnerId) store,
    ];
    if (kept.length == shown.length) return;
    results = List.unmodifiable(kept);
    _notify();
  }

  /// Changes only the search text.
  Future<void> search(String text) => apply(filters.copyWith(text: text));

  /// Back to the whole list in the recommended order, keeping nothing.
  Future<void> reset() => apply(const DirectoryFilters());

  Future<List<DirectoryStore>> _all(DirectoryFilters wanted) async {
    final all = <DirectoryStore>[];
    for (var page = 0; page < maxPages; page++) {
      final answer = await repository.stores(
        latitude: _latitude,
        longitude: _longitude,
        offset: all.length,
        filters: wanted,
      );
      all.addAll(answer.items);
      if (answer.items.isEmpty || all.length >= answer.total) break;
    }
    return all;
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
