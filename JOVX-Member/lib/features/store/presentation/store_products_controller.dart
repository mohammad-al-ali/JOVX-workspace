import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/app/jovx_tab_freshness.dart';
import '../../home/domain/home_offer.dart';
import '../data/store_products_repository.dart';
import '../domain/store_catalog.dart';
import '../domain/store_sections.dart';

/// One list the server was asked for: its query, its seed (the original
/// state's random listing only) and the pages that arrived. Anything that
/// makes one list different from another joins the fields here.
class _Listing {
  _Listing(this.query, {this.placeholder = false, this.sectioned = false})
    : next = placeholder ? null : 0;

  /// A category tab in sections, one per partner: its pages are pages of
  /// [sections], not of [products], and [next] and [total] count sections.
  /// Turns false when the server turns out to have no such route.
  bool sectioned;

  /// What arrived so far of a [sectioned] list, in the server's order.
  List<StoreSection> sections = const [];
  final shownSections = <String>{};

  final StoreQuery query;

  /// The seed of a random listing, made when its first page is asked and
  /// reused for every later page, so scrolling never reshuffles; null for any
  /// other list.
  int? seed;

  /// Stands for a list nobody asked for yet, while the page is out of sight:
  /// it has no pages, no next page, and is asked for when the page is back.
  final bool placeholder;

  /// What arrived so far, in the server's order.
  List<HomeOffer> products = const [];
  final shown = <String>{};

  /// Where the next page starts; null when there is none to ask for.
  int? next;
  int? total;

  /// The first page arrived.
  bool arrived = false;

  /// The hearts the member sees are replaced by what this listing's first
  /// page says when it arrives (a refresh keeps the old list, and its hearts,
  /// on screen until then).
  bool replaceHearts = false;

  /// Nothing to show: no product, or no section for a [sectioned] list.
  bool get isEmpty => sectioned ? sections.isEmpty : products.isEmpty;

  /// The list that was on screen when this one was asked for again after a
  /// long time away. If this one's first page does not arrive, it shows again.
  _Listing? fallback;
}

/// The Store's product list, a page at a time. The server searches, filters
/// and orders; this only keeps what arrived and asks for the next page.
///
/// The server also keeps each account's favourites; this shows what the pages
/// said and turns a heart while its change is on the way.
///
/// The Store's original state is the opening list: no search text, every
/// category, no filter, the default order. When the page's tab is left
/// ([leave], owner decision 2026-12-15) the page goes back to it at once; the
/// opening list is kept while the member searches or filters, so showing it
/// again asks the server nothing. Back on the tab ([resume]) the kept list
/// stays when the member was away [staleAfter] or less, and is asked for again
/// after more.
///
/// The opening list is the random listing ([randomOpening]): the server
/// orders it by a seed, which this makes when the list's first page is asked
/// and keeps for all its pages and for as long as the list is kept. A pull to
/// refresh, or a return after more than [staleAfter], starts the list again
/// with a new seed. A server that does not know the random order makes the
/// opening list ask the recommended one instead, for the rest of the session.
class StoreProductsController extends ChangeNotifier {
  /// Away from the Store for longer than this, the member finds its list
  /// fresh; within it, the same results stay. The Partners page's number.
  static const staleAfter = jovxTabStaleAfter;

  static const _opening = StoreQuery();

  final StoreProductsSource source;

  /// Where a favourite is marked; null when this list has no hearts.
  final StoreFavoritesSource? favoritesSource;

  /// Whether the opening list is asked in the random order. The Store's
  /// «الكل» tab is; a partner's page, which reuses this controller for one
  /// partner's products, is not.
  final bool randomOpening;

  /// Where a category's sections come from; null when this list has none
  /// (a partner's page), and the category shows its flat list.
  final StoreSectionsSource? sectionsSource;

  /// [clock] says what time it is, for [staleAfter]; [randomSeed] makes a
  /// seed from 0 to [StoreProductsRepository.maxSeed] each time a random
  /// listing asks its first page. Tests pass their own.
  StoreProductsController({
    this.source = const StoreProductsRepository(),
    StoreFavoritesSource? favorites,
    DateTime Function()? clock,
    int Function()? randomSeed,
    this.randomOpening = true,
    StoreSectionsSource? sections,
  }) : favoritesSource = favorites ?? _favoritesOf(source),
       sectionsSource = sections ?? _sectionsOf(source),
       _clock = clock ?? DateTime.now,
       _randomSeed = randomSeed ?? _newSeed;

  final DateTime Function() _clock;
  final int Function() _randomSeed;

  static final _random = Random();
  static int _newSeed() => _random.nextInt(StoreProductsRepository.maxSeed + 1);

  /// The server answered 404 to the sections route: it does not have it. A
  /// category shows its flat list from then on (this session).
  bool _sectionsRefused = false;

  bool _sectionedFor(StoreQuery query) =>
      sectionsSource != null && !_sectionsRefused && query.showsPartnerSections;

  /// The partners whose section the member folded, in the category the
  /// member is on. Forgotten when the category changes and when the tab is
  /// left.
  final _collapsed = <String>{};

  /// Whether the member folded the partner's section.
  bool isCollapsed(String partnerId) => _collapsed.contains(partnerId);

  /// Folds the partner's section, or opens it again.
  void toggleSection(String partnerId) {
    if (!_collapsed.remove(partnerId)) _collapsed.add(partnerId);
    _notify();
  }

  /// The server answered 400 to a random request: it does not know the order.
  /// The opening list asks the recommended one from then on (this session).
  bool _randomRefused = false;

  /// The list's own source marks the favourites when it can.
  static StoreFavoritesSource? _favoritesOf(Object source) =>
      source is StoreFavoritesSource ? source : null;

  static StoreSectionsSource? _sectionsOf(Object source) =>
      source is StoreSectionsSource ? source : null;

  _Listing _current = _Listing(_opening);

  /// The opening list as the member left it for a search or a filter, kept so
  /// leaving the tab can show it again without asking. Null when none is held.
  _Listing? _original;

  /// The products shown so far, in the server's order. While the list asked
  /// again after a long time away has no first page yet, the list that was
  /// shown stays.
  List<HomeOffer> get products => _shown.products;

  /// The list on screen: the current one, or the one it replaces until its
  /// first page arrives.
  _Listing get _shown {
    final current = _current;
    if (!current.arrived) {
      final before = current.fallback;
      if (before != null) return before;
    }
    return current;
  }

  /// The shown list is a category's sections, one per partner.
  bool get showsSections => _shown.sectioned;

  /// The sections shown so far, in the server's order; empty unless
  /// [showsSections].
  List<StoreSection> get sections => _shown.sections;

  /// Nothing is shown: no product, or no section.
  bool get shownEmpty => _shown.isEmpty;

  /// The list asked again is on its way while the one that was shown stays:
  /// the screen shows no "more" row for it.
  bool get refreshing => loading && !identical(_shown, _current);
  List<StoreCategory> categories = const [];

  /// What the shown list is for.
  StoreQuery get query => _current.query;

  /// A page is on its way.
  bool loading = false;

  /// The last page asked for did not arrive; [loadMore] asks again.
  bool failed = false;

  /// How many products the query has in all; null until the server said.
  int? get total => _current.total;

  bool _opened = false;
  bool _disposed = false;

  /// Answers for an earlier query, refresh or tab visit are dropped.
  int _generation = 0;

  /// The page's tab is out of sight, since when; null while shown.
  DateTime? _hiddenAt;

  /// Counts the times the tab was left, for the answers that must not reach
  /// a list of a later visit.
  int _leaves = 0;
  final _favorites = <String>{};

  /// Products whose heart was tapped and the server has not answered yet.
  final _savingFavorites = <String>{};

  /// Whether the signed-in account marked the product as a favourite.
  bool isFavorite(String productId) => _favorites.contains(productId);

  /// Turns the product's heart and tells the server; answers the new state.
  ///
  /// The heart turns at once and turns back when the server refuses; the
  /// error is thrown on for the screen to explain. Null when nothing was
  /// sent: an earlier tap on the same product is still on its way.
  Future<bool?> toggleFavorite(String productId) async {
    final target = favoritesSource;
    if (target == null || !_savingFavorites.add(productId)) return null;
    final favorite = !_favorites.contains(productId);
    final leaves = _leaves;
    _mark(productId, favorite);
    _notify();
    try {
      await target.setFavorite(productId, favorite: favorite);
      // Only the list the tap was made on loses the product: not one the
      // page went back to, or asked for, after the member left the tab.
      if (!favorite && query.favoritesOnly && leaves == _leaves) {
        _leaveFavoritesList(productId);
      }
      return favorite;
    } catch (_) {
      _mark(productId, !favorite);
      rethrow;
    } finally {
      _savingFavorites.remove(productId);
      _notify();
    }
  }

  void _mark(String productId, bool favorite) =>
      favorite ? _favorites.add(productId) : _favorites.remove(productId);

  /// A product that stopped being a favourite leaves the favourites list.
  void _leaveFavoritesList(String productId) {
    final listing = _current;
    final kept = [
      for (final product in listing.products)
        if (product.id != productId) product,
    ];
    if (kept.length == listing.products.length) return;
    listing.products = kept;
    // The server's list is one shorter now, so its next page starts one
    // earlier.
    final next = listing.next, count = listing.total;
    if (next != null && next > 0) listing.next = next - 1;
    if (count != null && count > 0) listing.total = count - 1;
  }

  /// Whether the server has products after the ones shown.
  bool get hasMore => _current.next != null;

  /// The first page has not arrived yet, and nothing else is shown meanwhile.
  ///
  /// Also while the pages that arrived hold nothing to show (every section of
  /// them was dropped) and the server has more: the page asks on, so no empty
  /// state shows in between.
  bool get waitingForFirstPage =>
      shownEmpty && (loading || (_shown.arrived && hasMore && !failed));

  /// The first visit loads the categories and the first page; later visits
  /// keep the list as the member left it.
  Future<void> open() async {
    if (_opened) return;
    _opened = true;
    unawaited(_loadCategories());
    await _ask();
  }

  /// Starts the list again from the first page, for the same query (a pull
  /// to refresh, as on the Partners page). What was kept of the opening list
  /// is dropped. The list on screen stays, with its hearts, until the new
  /// first page arrives, and stays if that page does not; the new pages then
  /// say again which products are favourites. The opening list gets a new
  /// seed.
  ///
  /// [accountChanged]: the member signed in or out, so the list and the
  /// hearts on screen belong to another account: they go at once, and the
  /// page shows its loading state.
  Future<void> refresh({bool accountChanged = false}) {
    _opened = true;
    unawaited(_loadCategories());
    _original = null;
    return accountChanged
        ? _restart(query, forgetHearts: true)
        : _restart(query, keepShown: true, replaceHearts: true);
  }

  /// Shows another search, category, filter or order from its first page.
  /// [accountChanged]: the member signed in or out, so what was kept and the
  /// hearts belong to another account.
  ///
  /// A request while the page is out of sight (Home's) is answered at once;
  /// the tab being shown afterwards finds it there and asks nothing more.
  Future<void> show(StoreQuery next, {bool accountChanged = false}) {
    if (next == query) return Future.value();
    // What the member folded stays while the category does.
    if (next.categoryId != query.categoryId) _collapsed.clear();
    final current = _current;
    if (next == _opening || accountChanged) {
      _original = null;
    } else if (current.query == _opening && current.arrived) {
      // Leaving the opening list for another: keep it, for leave().
      _original = current;
    }
    return _restart(next, forgetHearts: accountChanged);
  }

  Future<void> _restart(
    StoreQuery next, {
    bool forgetHearts = false,
    bool keepShown = false,
    bool replaceHearts = false,
  }) {
    _generation++;
    _hiddenAt = null;
    final before = _current;
    // What stays is what is on screen: the list being replaced, or, when it
    // has not arrived itself yet, the one it was waiting to replace.
    _current = _Listing(next, sectioned: _sectionedFor(next))
      ..replaceHearts = replaceHearts
      ..fallback = keepShown
          ? (before.arrived ? before : before.fallback)
          : null;
    if (forgetHearts) {
      _favorites.removeWhere((id) => !_savingFavorites.contains(id));
    }
    loading = false;
    failed = false;
    return _ask();
  }

  /// The page left its tab (owner decision 2026-12-15): it goes back to the
  /// opening list at once and notes when. Nothing is asked of the server: the
  /// opening list kept for it shows again, whatever the member had narrowed
  /// it to is dropped, and a page or a search on its way is dropped with it.
  /// When no opening list is held (Home's request opened the Store on
  /// another list first), the page stands empty until [resume] asks for it.
  void leave() {
    if (_hiddenAt != null) return;
    _hiddenAt = _clock();
    _leaves++;
    _collapsed.clear();
    // Already there: its list, and a page on its way for it, stay.
    if (query == _opening) return;
    _generation++;
    loading = false;
    failed = false;
    _current = _original ?? _Listing(_opening, placeholder: true);
    _original = null;
    _notify();
  }

  /// The page's tab is shown again. After more than [staleAfter] away, or
  /// with no list held, the opening list is asked for again from its first
  /// page; if that page does not arrive, the list that was shown stays.
  /// Within [staleAfter] the same results stay and nothing is asked. Nothing
  /// is asked either when a request already started a list meanwhile.
  Future<void> resume() async {
    final since = _hiddenAt;
    if (since == null) return;
    _hiddenAt = null;
    final current = _current;
    if (!current.placeholder && _clock().difference(since) <= staleAfter) {
      // The page may have been too short to look for more while parked.
      _notify();
      return;
    }
    await _restart(current.query, keepShown: true);
  }

  /// Asks for the next page; does nothing while one is on its way, when the
  /// list has ended, or while the page is out of sight.
  Future<void> loadMore() => _hiddenAt != null ? Future.value() : _ask();

  Future<void> _ask() async {
    final listing = _current;
    final offset = listing.next;
    if (loading || offset == null) return;
    final generation = _generation;
    loading = true;
    failed = false;
    _notify();
    try {
      final sectionPage = await _fetchSections(listing, offset);
      final HomeOfferPage? page = listing.sectioned
          ? null
          : await _fetch(listing, offset);
      if (generation != _generation) return;
      if (listing.replaceHearts) {
        // What the new pages say replaces what the old list showed.
        listing.replaceHearts = false;
        _favorites.removeWhere((id) => !_savingFavorites.contains(id));
      }
      if (sectionPage != null) {
        // The day's order can move once while the member scrolls: a partner
        // already shown is not shown twice.
        listing.sections = [
          ...listing.sections,
          for (final section in sectionPage.sections)
            if (listing.shownSections.add(section.partnerId)) section,
        ];
        for (final section in sectionPage.sections) {
          _markAll(section.products);
        }
        // A next page that does not move forward ends the list, so a server
        // that repeats itself cannot keep the page asking.
        final next = sectionPage.nextOffset;
        listing.next = next != null && next > offset ? next : null;
        listing.total = sectionPage.total;
      } else if (page != null) {
        // The day's order can move once while the member scrolls (a product
        // added or sold out): a product already shown is not shown twice.
        listing.products = [
          ...listing.products,
          for (final product in page.offers)
            if (listing.shown.add(product.id)) product,
        ];
        _markAll(page.offers);
        listing.next = page.nextOffset;
        listing.total = page.total;
      }
      listing.arrived = true;
      listing.fallback = null;
    } catch (_) {
      if (generation != _generation) return;
      final back = listing.fallback;
      if (back != null && !listing.arrived) {
        // Asked again after a long time away and offline: the list the
        // member had stays.
        _current = back;
      } else {
        failed = true;
      }
    } finally {
      if (generation == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  /// The products' hearts as the server said them. A heart that is being
  /// changed keeps what the member chose.
  void _markAll(List<HomeOffer> products) {
    for (final product in products) {
      if (!_savingFavorites.contains(product.id)) {
        _mark(product.id, product.favorite);
      }
    }
  }

  /// One page of the sections of a [_Listing.sectioned] listing; null for any
  /// other listing.
  ///
  /// When the server answers that it has no such route (see
  /// [StoreSectionsUnsupported]: a 404), the category's first page is asked
  /// again as the flat list it was before, and the sections are not asked
  /// again this session. A later page that is refused is a failure like any
  /// other.
  Future<StoreSectionPage?> _fetchSections(_Listing listing, int offset) async {
    final categoryId = listing.query.categoryId;
    final target = sectionsSource;
    if (!listing.sectioned || categoryId == null || target == null) {
      listing.sectioned = false;
      return null;
    }
    try {
      return await target.sections(categoryId, offset: offset);
    } on StoreSectionsUnsupported {
      if (listing.arrived) rethrow;
      _sectionsRefused = true;
      listing.sectioned = false;
      return null;
    }
  }

  /// One page of [listing]. The opening list asks the random order with the
  /// listing's seed, made now when the first page is asked and kept for the
  /// pages after it.
  ///
  /// When the server answers that it does not know the random order (see
  /// [StoreRandomUnsupported]: a 400 to a request that was valid), the
  /// listing's first page is asked again in today's recommended order and
  /// the random order is not asked again this session. A later page that is
  /// refused is a failure like any other: the list is not mixed from two
  /// orders.
  Future<HomeOfferPage> _fetch(_Listing listing, int offset) async {
    final random =
        randomOpening && !_randomRefused && listing.query == _opening;
    final seed = random ? (listing.seed ??= _randomSeed()) : null;
    try {
      return await source.products(listing.query, offset: offset, seed: seed);
    } on StoreRandomUnsupported {
      if (listing.arrived) rethrow;
      _randomRefused = true;
      listing.seed = null;
      return source.products(listing.query, offset: offset);
    }
  }

  /// The chips are a convenience: without them the list still works, and the
  /// next refresh asks again.
  Future<void> _loadCategories() async {
    try {
      final loaded = await source.categories();
      if (_disposed) return;
      categories = loaded;
      _notify();
    } catch (_) {}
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
