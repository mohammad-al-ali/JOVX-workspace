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

  /// The text of the search shown, trimmed; empty when there is none.
  String searchQuery = '';

  /// The server's matches for [searchQuery], in its order; null while the
  /// first answer for it is awaited or when there is no search.
  List<DirectoryStore>? searchResults;
  bool searching = false;

  /// The last search failed; [searchResults] is null.
  bool searchFailed = false;

  int _searchTurn = 0;

  /// Asks the server for the stores matching [text] (store name, category or
  /// product name). Only the answer to the latest call is kept. An empty
  /// text ends the search.
  Future<void> search(String text) async {
    var query = text.trim();
    if (query.length > PartnerDirectoryRepository.maxQueryLength) {
      query = query.substring(0, PartnerDirectoryRepository.maxQueryLength);
    }
    final turn = ++_searchTurn;
    searchQuery = query;
    searchFailed = false;
    if (query.isEmpty) {
      searchResults = null;
      searching = false;
      _notify();
      return;
    }
    searching = true;
    if (searchResults != null && query != _resultsQuery) searchResults = null;
    _notify();
    try {
      final found = <DirectoryStore>[];
      for (var page = 0; page < maxPages; page++) {
        final answer = await repository.stores(
          latitude: _latitude,
          longitude: _longitude,
          offset: found.length,
          query: query,
        );
        if (turn != _searchTurn) return;
        found.addAll(answer.items);
        if (answer.items.isEmpty || found.length >= answer.total) break;
      }
      searchResults = List.unmodifiable(found);
      _resultsQuery = query;
    } catch (_) {
      if (turn != _searchTurn) return;
      searchResults = null;
      searchFailed = true;
    } finally {
      if (turn == _searchTurn) {
        searching = false;
        _notify();
      }
    }
  }

  String _resultsQuery = '';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
