import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/app/jovx_tab_freshness.dart';
import '../domain/partner_directory.dart';

enum PartnerDirectoryStatus {
  /// Not asked yet, or asking for the first time.
  idle,
  ready,

  /// The server has no directory; the legacy partner list stays.
  unavailable,

  /// The first attempt failed; the legacy list shows until a retry works.
  failed,
}

/// One listing: the stores the server sent, page by page, for one set of
/// filters (and, for the random listing, one seed).
class _Listing {
  final DirectoryFilters filters;

  /// The seed of a random listing, kept for every page of it; null otherwise.
  final int? seed;
  final stores = <DirectoryStore>[];
  final _ids = <String>{};

  /// When its first page arrived.
  final DateTime loadedAt;

  /// How many stores the server has sent so far: the next page's offset. It
  /// counts what was received, not what is shown.
  int received = 0;
  int total = 0;

  /// The server sent an empty page before reaching [total].
  bool exhausted = false;

  _Listing(this.filters, this.seed, this.loadedAt);

  bool get hasMore => !exhausted && received < total;

  void add(DirectoryPage page) {
    total = page.total;
    received += page.items.length;
    if (page.items.isEmpty) exhausted = true;
    // The day's order can move while the member scrolls: a store already
    // shown is not shown twice.
    for (final store in page.items) {
      if (_ids.add(store.id)) stores.add(store);
    }
  }

  /// A partner's stores left the list (it stopped being a favourite): the
  /// server's list is that much shorter, so its next page starts earlier.
  void removeWhere(bool Function(DirectoryStore store) test) {
    final gone = stores.where(test).length;
    if (gone == 0) return;
    stores.removeWhere(test);
    _ids
      ..clear()
      ..addAll(stores.map((store) => store.id));
    received = max(0, received - gone);
    total = max(0, total - gone);
  }
}

/// The partners page data: the store categories and the list for the member's
/// search and filters, which the server applies, one page at a time.
///
/// Every list is a listing: its first page when the filters change or the page
/// is refreshed, then [loadMore] for the next. Only the answer to the latest
/// listing counts: an answer for older filters, an older seed or an older
/// refresh is dropped, pages included.
///
/// The page's original state (see [DirectoryFilters.isRandomListing]) is the
/// random listing. Its seed is made when the listing starts and reused for all
/// its pages, so scrolling never reshuffles. Coming back to it after more than
/// [staleAfter] away starts it again, with a new seed.
class PartnerDirectoryController extends ChangeNotifier {
  /// Stores asked for in one page.
  static const pageSize = 20;

  /// Away from a list for longer than this, the member finds it fresh (owner
  /// decision 2026-12-14); within it, the same results stay.
  static const staleAfter = jovxTabStaleAfter;

  final PartnerDirectoryRepository repository;
  final int Function() _randomSeed;
  final DateTime Function() _clock;

  /// [randomSeed] gives a seed from 0 to [DirectoryFilters.maxSeed] each time
  /// a random listing starts; [clock] says what time it is. Tests pass their
  /// own.
  PartnerDirectoryController(
    this.repository, {
    int Function()? randomSeed,
    DateTime Function()? clock,
  }) : _randomSeed = randomSeed ?? _newSeed,
       _clock = clock ?? DateTime.now;

  static final _random = Random();
  static int _newSeed() => _random.nextInt(DirectoryFilters.maxSeed + 1);

  PartnerDirectoryStatus status = PartnerDirectoryStatus.idle;

  /// Visible categories in administration's order; empty until they come, or
  /// when the server has none.
  List<StoreCategory> categories = const [];

  /// What the member asked for.
  DirectoryFilters filters = const DirectoryFilters();

  /// The first page of the listing for [filters] is on its way.
  bool loading = false;

  /// The first page for [filters] failed.
  bool listFailed = false;

  /// A later page is on its way.
  bool loadingMore = false;

  /// The last later page failed; [loadMore] asks again.
  bool moreFailed = false;

  /// How many stores the server lists in all, once the whole directory has
  /// been seen at the default filters; null until then. It counts stores, as
  /// the categories' counts do.
  int? allCount;

  /// How many stores of featured partners there are; null until asked. The
  /// «مميزون» chip shows only when this is above zero.
  int? featuredCount;

  double? _latitude, _longitude;
  bool _disposed = false;

  /// Bumped whenever a listing starts, is restored or the page is parked:
  /// answers asked before it are dropped.
  int _turn = 0;
  bool _categoriesAsked = false;
  bool _featuredAsked = false;

  _Listing? _current;

  /// The random listing as the member left it (for another list, or by
  /// leaving the tab), kept to come back to within [staleAfter] of [_awaySince].
  _Listing? _awayListing;
  DateTime? _awaySince;

  /// The page's tab is out of sight, since when; null while shown.
  DateTime? _hiddenAt;

  /// A listing was started at least once.
  bool _started = false;

  bool get ready => status == PartnerDirectoryStatus.ready;

  /// The stores to show, in the server's order; null while the first page is
  /// awaited or failed.
  List<DirectoryStore>? get shown {
    final current = _current;
    return current == null ? null : UnmodifiableListView(current.stores);
  }

  /// The server has stores after the ones shown.
  bool get hasMore => ready && (_current?.hasMore ?? false);

  /// The listing is complete: nothing more to ask.
  bool get fullyLoaded => _current != null && !_current!.hasMore;

  /// Whether the stores were loaded for this location (null: none).
  bool loadedFor(double? latitude, double? longitude) =>
      status != PartnerDirectoryStatus.idle &&
      _latitude == latitude &&
      _longitude == longitude;

  /// Asks for the first page of the listing for the current filters, with the
  /// member's location: the first load, a pull to refresh ([refresh]) or a new
  /// location. What is shown stays until the new first page arrives.
  Future<void> load({
    double? latitude,
    double? longitude,
    bool refresh = false,
  }) async {
    if (status == PartnerDirectoryStatus.unavailable) return;
    _latitude = latitude;
    _longitude = longitude;
    // What was kept belongs to the old location or the old refresh.
    _awayListing = null;
    if (!_categoriesAsked) {
      _categoriesAsked = true;
      // Independent of the stores: the page works without chips.
      unawaited(loadCategories());
    }
    if (!_featuredAsked || refresh) {
      _featuredAsked = true;
      unawaited(_loadFeaturedCount());
    }
    await _start(filters, keepShown: true);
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

  /// One small request tells whether any partner has a tier, for the
  /// «مميزون» chip, without loading the list.
  Future<void> _loadFeaturedCount() async {
    try {
      final answer = await repository.stores(
        limit: 1,
        filters: const DirectoryFilters(tier: DirectoryTierFilter.featured),
      );
      featuredCount = answer.total;
    } catch (_) {
      // No chip until the next refresh.
      _featuredAsked = false;
    }
    _notify();
  }

  /// Shows the stores matching [next], from their first page.
  ///
  /// Coming back to the random listing within [staleAfter] of leaving it shows
  /// what was kept, without asking the server; later, or from nothing, it
  /// starts again with a new seed. Asking for what is already shown does
  /// nothing, unless its first page failed.
  Future<void> apply(DirectoryFilters next) {
    var text = next.text.trim();
    if (text.length > PartnerDirectoryRepository.maxQueryLength) {
      text = text.substring(0, PartnerDirectoryRepository.maxQueryLength);
    }
    final wanted = next.copyWith(text: text);
    if (wanted == filters && !listFailed && (loading || _current != null)) {
      return Future.value();
    }
    _hiddenAt = null;
    if (filters.isRandomListing && !wanted.isRandomListing) _keepRandom();
    final away = _awayListing;
    final since = _awaySince;
    if (wanted.isRandomListing && away != null && since != null) {
      _awayListing = null;
      if (_clock().difference(since) <= staleAfter) {
        // Back within the time: what the member left, asked of no one.
        _turn++;
        filters = wanted;
        _current = away;
        _resetState();
        _notify();
        return Future.value();
      }
    }
    return _start(wanted);
  }

  /// Remembers the random listing, when it is the one shown, to come back to.
  void _keepRandom() {
    final current = _current;
    if (current != null && current.filters.isRandomListing) {
      _awayListing = current;
      _awaySince = _clock();
    }
  }

  /// The first page failed: asks for it again.
  Future<void> retry() => _start(filters);

  /// Changes only the search text.
  Future<void> search(String text) => apply(filters.copyWith(text: text));

  /// Back to the random list, keeping nothing else.
  Future<void> reset() => apply(const DirectoryFilters());

  /// The page left its tab (owner decision 2026-12-14): it goes back to its
  /// original state at once, asking nothing, and notes when. Back in view,
  /// [resume] decides whether that list is still fresh.
  void leave() {
    if (_hiddenAt != null) return;
    _hiddenAt = _clock();
    if (filters.isRandomListing) {
      // Already there: its listing, and anything on its way, stay.
      _keepRandom();
      return;
    }
    _turn++;
    _resetState();
    filters = const DirectoryFilters();
    _current = _awayListing;
    _notify();
  }

  /// The page's tab is shown again. Away from the random list for longer than
  /// [staleAfter] it asks for it again (with a new seed); within it the same
  /// results stay. Nothing is asked when something already started a list
  /// meanwhile (Home's requests are answered while the page is parked).
  Future<void> resume() async {
    if (_hiddenAt == null) return;
    _hiddenAt = null;
    if (!_started || loading || status == PartnerDirectoryStatus.unavailable) {
      return;
    }
    final away = _awayListing;
    final since = _awaySince;
    if (ready &&
        away != null &&
        since != null &&
        identical(away, _current) &&
        _clock().difference(since) <= staleAfter) {
      _awayListing = null;
      return;
    }
    await _start(filters, keepShown: ready && _current != null);
  }

  /// A partner stopped being a favourite while the list of favourites is shown:
  /// its stores leave the list, as the server's list would no longer have
  /// them. Nothing is asked again, so the list does not jump while the member
  /// looks at it; the next request brings the server's own.
  void leaveFavourites(String springPartnerId) {
    final current = _current;
    if (!filters.favouritesOnly || current == null) return;
    final before = current.stores.length;
    current.removeWhere((store) => store.partnerId == springPartnerId);
    if (current.stores.length != before) _notify();
  }

  /// Asks for the next page of the shown listing, with the same seed. Does
  /// nothing while a page is on its way or when the listing is complete.
  Future<void> loadMore() async {
    final listing = _current;
    if (listing == null || !ready || !listing.hasMore) return;
    if (loading || loadingMore) return;
    final turn = _turn;
    loadingMore = true;
    moreFailed = false;
    _notify();
    try {
      final page = await repository.stores(
        latitude: _latitude,
        longitude: _longitude,
        offset: listing.received,
        limit: pageSize,
        seed: listing.seed,
        filters: listing.filters,
      );
      if (turn != _turn) return;
      listing.add(page);
    } catch (_) {
      if (turn != _turn) return;
      moreFailed = true;
    } finally {
      if (turn == _turn) {
        loadingMore = false;
        _notify();
      }
    }
  }

  /// Starts the listing for [wanted]: a new seed if it is the random one. With
  /// [keepShown] the list on screen stays until the first page arrives (a
  /// refresh); otherwise it gives way to a loading state.
  Future<void> _start(DirectoryFilters wanted, {bool keepShown = false}) async {
    final turn = ++_turn;
    _started = true;
    _hiddenAt = null;
    if (wanted.isRandomListing) _awayListing = null;
    filters = wanted;
    final shownBefore = keepShown ? _current : null;
    _current = shownBefore;
    _resetState();
    loading = true;
    _notify();
    final seed = wanted.isRandomListing ? _randomSeed() : null;
    try {
      final page = await repository.stores(
        latitude: _latitude,
        longitude: _longitude,
        limit: pageSize,
        seed: seed,
        filters: wanted,
      );
      if (turn != _turn) return;
      final listing = _Listing(wanted, seed, _clock())..add(page);
      _current = listing;
      status = PartnerDirectoryStatus.ready;
      if (_countsAll(wanted)) allCount = page.total;
    } on PartnerDirectoryUnavailable {
      if (turn != _turn) return;
      status = PartnerDirectoryStatus.unavailable;
      _current = null;
    } catch (_) {
      if (turn != _turn) return;
      if (shownBefore == null) {
        // The legacy list keeps the page usable before the directory has been
        // seen; once it has, the failure is shown on the list.
        _current = null;
        listFailed = true;
        if (!ready) status = PartnerDirectoryStatus.failed;
      }
      // A refresh that fails leaves what is shown.
    } finally {
      if (turn == _turn) {
        loading = false;
        _notify();
      }
    }
  }

  /// Every store of the directory is in the listing for these filters.
  static bool _countsAll(DirectoryFilters filters) =>
      filters.text.trim().isEmpty &&
      filters.categoryId == null &&
      filters.tier == DirectoryTierFilter.any &&
      !filters.favouritesOnly;

  void _resetState() {
    loading = false;
    listFailed = false;
    loadingMore = false;
    moreFailed = false;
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
