import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show TileLayer;

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/localization/jovx_partner_search_strings.dart';
import '../../../core/localization/jovx_partners_page_strings.dart';
import '../../../core/location/jovx_location.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../ads/domain/sponsored_ads.dart';
import '../../ads/presentation/sponsored_ad_banner.dart';
import '../../ads/presentation/sponsored_ad_destination.dart';
import '../../ads/presentation/sponsored_ads_controller.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../auth/presentation/guest_gate.dart';
import '../data/partner_directory_repository.dart';
import '../domain/partner_directory.dart';
import '../domain/partner_experience_utils.dart';
import '../domain/partner_map.dart';
import 'partner_details_screen.dart';
import 'jovx_partner_card.dart';
import 'partner_directory_controller.dart';
import 'widgets/partners_category_rail.dart';
import 'widgets/partners_map_sheet.dart';
import 'widgets/partners_results_bar.dart';
import 'widgets/partners_search_bar.dart';
import 'widgets/partners_sort_sheet.dart';
import 'widgets/partners_status_cards.dart';
import 'widgets/partners_tier_sections.dart';
import 'partner_favorite.dart';
import 'partner_favourites_controller.dart';
import 'partners_map_controller.dart';

class PartnersScreen extends StatefulWidget {
  final JovxController controller;
  final bool listenToController;

  /// The Spring stores directory; tests pass their own.
  final PartnerDirectoryRepository? directoryRepository;

  /// The page's list, when the owner of the page keeps it (tests, to give it a
  /// clock and a random source). It is then not disposed here, and
  /// [directoryRepository] is not used.
  final PartnerDirectoryController? directoryController;

  /// Replaces the OpenStreetMap tiles of the map sheet, in tests.
  final TileLayer? mapTiles;

  /// Set to true to open the page on the «مميزون» chip (Home's "view all" of
  /// the featured partners), in the default order. Clears the search, the
  /// filters and the favorites switch. The page turns it back to false once
  /// done.
  static final showFeaturedRequest = ValueNotifier<bool>(false);

  /// Set to true, once the member's location is known, to open the page on
  /// the whole list sorted by nearest (Home's "nearby partners"). The page
  /// turns it back to false once done.
  static final showNearestRequest = ValueNotifier<bool>(false);

  /// The tab shown now, when the page sits in the shell's tabs. The page goes
  /// back to its original state when this leaves [tabIndex] (owner decision
  /// 2026-12-14); a page opened over it does not change it. Null: the page is
  /// not in tabs and never resets itself.
  final ValueListenable<int>? activeTab;

  /// The index of the partners tab in [activeTab].
  final int tabIndex;

  /// How long the typing must pause before the server is asked.
  static const searchPause = Duration(milliseconds: 350);

  /// The next page is asked for when the list comes this near its end.
  static const loadAheadPixels = 600.0;

  const PartnersScreen({
    super.key,
    required this.controller,
    this.listenToController = true,
    this.directoryRepository,
    this.directoryController,
    this.mapTiles,
    this.activeTab,
    this.tabIndex = 1,
  });

  @override
  State<PartnersScreen> createState() => _PartnersScreenState();
}

class _PartnersScreenState extends State<PartnersScreen> {
  final Stopwatch _screenWatch = Stopwatch();
  final search = TextEditingController();
  final ads = SponsoredAdsController(AdSlot.partnersList);

  late final PartnerDirectoryController directory =
      widget.directoryController ??
      PartnerDirectoryController(
        widget.directoryRepository ?? const SpringPartnerDirectoryRepository(),
      );

  bool locating = false;
  Timer? _searchTimer;
  final _scroll = ScrollController();

  /// The tier sections the member folded (null: the regular partners). Kept
  /// while the member stays on the page; forgotten when the page resets or
  /// the chip changes.
  final Set<PartnerTier?> _collapsed = {};

  /// Whether the page's tab was the shown one at the last change.
  late bool _tabShown;
  bool _handlingRequest = false;

  /// The directory entries of the cards on screen, by card id.
  Map<String, DirectoryEntry> _entries = const {};

  /// A check for the next page is already queued for after this frame.
  bool _pageCheckQueued = false;

  JovxController get controller => widget.controller;
  PartnerFavouritesController get favourites => controller.partnerFavourites;
  DirectoryFilters get filters => directory.filters;

  bool get _isTabShown =>
      widget.activeTab == null || widget.activeTab!.value == widget.tabIndex;

  @override
  void initState() {
    super.initState();
    directory.addListener(_directoryChanged);
    _tabShown = _isTabShown;
    PartnersScreen.showFeaturedRequest.addListener(_requests);
    PartnersScreen.showNearestRequest.addListener(_requests);
    widget.activeTab?.addListener(_tabChanged);
    _screenWatch.start();
    unawaited(ads.load());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      JovxPerformanceTelemetry.recordDuration(
        category: 'screen',
        name: 'partners.first_frame',
        durationMs: _screenWatch.elapsedMilliseconds,
      );
      if (!mounted) return;
      _loadInitial();
      _loadDirectory();
      // A request made before the page was first built.
      _requests();
    });
  }

  @override
  void didUpdateWidget(covariant PartnersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeTab != widget.activeTab) {
      oldWidget.activeTab?.removeListener(_tabChanged);
      widget.activeTab?.addListener(_tabChanged);
      _tabShown = _isTabShown;
    }
  }

  @override
  void dispose() {
    PartnersScreen.showFeaturedRequest.removeListener(_requests);
    PartnersScreen.showNearestRequest.removeListener(_requests);
    widget.activeTab?.removeListener(_tabChanged);
    _scroll.dispose();
    _searchTimer?.cancel();
    directory.removeListener(_directoryChanged);
    if (widget.directoryController == null) directory.dispose();
    ads.dispose();
    search.dispose();
    super.dispose();
  }

  void _directoryChanged() {
    if (!mounted) return;
    setState(() {});
    // A page that arrived may leave the list short of the screen: look again
    // once it is laid out. Only a change of the list does this, never a fold.
    if (!_pageCheckQueued) {
      _pageCheckQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pageCheckQueued = false;
        _askForNextPage(fromScroll: false);
      });
    }
  }

  /// Asks for the next page when the member is near the end of the list. A
  /// page that failed waits for the member's retry instead, and a folded tier
  /// stops the list from asking by itself (a short list of folded cards would
  /// otherwise load every page): the member's scrolling still can.
  void _askForNextPage({required bool fromScroll, ScrollMetrics? metrics}) {
    if (!mounted || !directory.hasMore) return;
    if (directory.loading || directory.loadingMore || directory.moreFailed) {
      return;
    }
    if (!fromScroll && _collapsed.isNotEmpty) return;
    final ScrollMetrics? at =
        metrics ??
        (_scroll.hasClients && _scroll.position.hasContentDimensions
            ? _scroll.position
            : null);
    if (at == null || at.extentAfter >= PartnersScreen.loadAheadPixels) return;
    unawaited(directory.loadMore());
  }

  bool _scrolled(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _askForNextPage(fromScroll: true, metrics: notification.metrics);
    }
    return false;
  }

  /// Puts the page at the top with no search text and no folded section.
  void _resetPage() {
    _searchTimer?.cancel();
    search.clear();
    setState(_collapsed.clear);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Puts the page in [next]: that list, no search text, no folded section, at
  /// the top. [next] is the whole state of the filters, favorites included, so
  /// the default filters turn the favorites switch off too. Home's requests
  /// end here.
  void _showOnly(DirectoryFilters next) {
    _resetPage();
    unawaited(directory.apply(next));
  }

  /// Home's requests: the featured partners, or the whole list sorted by
  /// nearest. They are answered at once, also while the page is parked in
  /// another tab, so the tab switch that comes with them finds the requested
  /// state already there (and the page resets only when it is left, never when
  /// it is entered).
  void _requests() {
    if (!mounted || _handlingRequest) return;
    final nearest = PartnersScreen.showNearestRequest;
    final featured = PartnersScreen.showFeaturedRequest;
    if (!nearest.value && !featured.value) return;
    final next = nearest.value
        ? const DirectoryFilters(sort: DirectorySort.nearest)
        : const DirectoryFilters(tier: DirectoryTierFilter.featured);
    // Turning the flags off tells this listener again.
    _handlingRequest = true;
    nearest.value = false;
    featured.value = false;
    _handlingRequest = false;
    _showOnly(next);
  }

  /// The page leaving its tab: back to the original state (chip «الكل», the
  /// random order, no search, favorites off, at the top), so the member finds
  /// it so when coming back. Nothing is asked of the server then; coming back
  /// after more than five seconds asks for the list again.
  void _tabChanged() {
    final shown = _isTabShown;
    final left = _tabShown && !shown;
    final entered = !_tabShown && shown;
    _tabShown = shown;
    if (!mounted) return;
    if (left) {
      _resetPage();
      directory.leave();
    } else if (entered) {
      unawaited(directory.resume());
    }
  }

  Future<void> _loadInitial() async {
    final stopwatch = Stopwatch()..start();
    try {
      await Future.wait([
        controller.loadCatalog(),
        if (controller.loggedIn) favourites.load(),
      ]);
    } finally {
      JovxPerformanceTelemetry.recordDuration(
        category: 'screen_data',
        name: 'partners.initial_load',
        durationMs: stopwatch.elapsedMilliseconds,
        detail: 'partners=${controller.catalog?.partners.length ?? 0}',
      );
    }
  }

  /// The first page of the list for the member's location.
  void _loadDirectory() {
    unawaited(
      directory.load(
        latitude: controller.userLatitude,
        longitude: controller.userLongitude,
      ),
    );
  }

  Future<void> _refresh() async {
    await Future.wait([
      controller.loadCatalog(force: true),
      if (controller.loggedIn) favourites.load(force: true),
      directory.load(
        latitude: controller.userLatitude,
        longitude: controller.userLongitude,
        refresh: true,
      ),
      ads.load(),
    ]);
  }

  void _searchChanged(String _) {
    setState(() {});
    _searchTimer?.cancel();
    _searchTimer = Timer(PartnersScreen.searchPause, _runSearch);
  }

  void _runSearch() {
    _searchTimer?.cancel();
    if (!mounted) return;
    if (directory.ready) {
      unawaited(directory.search(search.text));
    } else {
      // The legacy list is searched on the phone.
      setState(() {});
    }
  }

  void _clearSearch() {
    _searchTimer?.cancel();
    search.clear();
    setState(() {});
    unawaited(directory.search(''));
  }

  PartnersChip get _chip {
    final categoryId = filters.categoryId;
    if (categoryId != null) return CategoryPartnersChip(categoryId);
    if (filters.tier == DirectoryTierFilter.featured) {
      return const FeaturedPartnersChip();
    }
    return const AllPartnersChip();
  }

  void _chipSelected(PartnersChip chip) {
    // Another chip is another list: its sections start open.
    if (chip != _chip) setState(_collapsed.clear);
    unawaited(
      directory.apply(switch (chip) {
        // «الكل» is also the default sort; the search and the favorites
        // heart stay as they are.
        AllPartnersChip() => filters.copyWith(
          categoryId: () => null,
          tier: DirectoryTierFilter.any,
          sort: DirectorySort.recommended,
        ),
        FeaturedPartnersChip() => filters.copyWith(
          categoryId: () => null,
          tier: DirectoryTierFilter.featured,
        ),
        // A category replaces «مميزون»: a chip is one list.
        CategoryPartnersChip(:final categoryId) => filters.copyWith(
          categoryId: () => categoryId,
          tier: DirectoryTierFilter.any,
        ),
      }),
    );
  }

  /// The heart beside the search box: the list narrows to the favorites and
  /// back. A visitor gets the shared gate sheet.
  Future<void> _toggleFavourites() async {
    if (!requireMemberOrGate(context, controller)) return;
    if (!mounted) return;
    unawaited(
      directory.apply(
        filters.copyWith(favouritesOnly: !filters.favouritesOnly),
      ),
    );
  }

  Future<void> _showSort() async {
    final sort = await showPartnersSortSheet(context, current: filters.sort);
    if (sort == null || !mounted) return;
    if (sort == DirectorySort.nearest && !controller.hasLocalLocation) {
      if (!await _locate()) return;
    }
    unawaited(directory.apply(filters.copyWith(sort: sort)));
  }

  /// Takes the member's position for this run of the app (not kept on the
  /// device); the directory is then asked again for the distances.
  Future<bool> _locate() async {
    if (locating) return false;
    setState(() => locating = true);
    try {
      final position = await locateJovx();
      if (!mounted) return false;
      await controller.saveLocalLocation(
        position.latitude,
        position.longitude,
        remember: false,
      );
      return true;
    } catch (error) {
      if (mounted) showJovxLocationError(context, error);
      return false;
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.listenToController) return _buildContent(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final catalog = controller.catalog;
    final legacy = catalog?.partners ?? const <PartnerSummary>[];

    // A new location asks the directory again, for the distances.
    if (directory.ready &&
        !directory.loading &&
        !directory.loadedFor(
          controller.userLatitude,
          controller.userLongitude,
        )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadDirectory();
      });
    }

    final ready = directory.ready;
    final shownStores = directory.shown;
    // Every store loaded so far, so a later page's store of a partner already
    // shown joins its card, and the cards keep their places.
    final shown = ready && shownStores != null
        ? directoryEntries(shownStores, legacy)
        : const <DirectoryEntry>[];
    _entries = {for (final entry in shown) entry.partner.id: entry};

    final rows = _dedupePartners(
      ready
          ? [for (final entry in shown) entry.partner]
          // No directory on the server: the legacy list, searched here.
          : partnerDiscoveryRows(
              source: _dedupePartners(legacy),
              filter: PartnerSmartFilter.all,
              query: search.text,
              category: JovxPartnersPageStrings.all,
              latitude: controller.userLatitude,
              longitude: controller.userLongitude,
            ),
    );

    final waiting = ready && shownStores == null;
    final featuredCount = directory.featuredCount;

    final header = <Widget>[
      PartnersSearchBar(
        controller: search,
        onChanged: _searchChanged,
        onSubmitted: _runSearch,
        onClear: _clearSearch,
        favouritesOnly: filters.favouritesOnly,
        // Only the directory's route knows the favorites: the legacy list has
        // no such filter.
        onFavourites: ready ? _toggleFavourites : null,
      ),
      if (ready) ...[
        const SizedBox(height: 10),
        PartnersCategoryRail(
          categories: directory.categories,
          selected: _chip,
          allCount: directory.allCount,
          featuredCount: featuredCount == null || featuredCount == 0
              ? null
              : featuredCount,
          onSelected: _chipSelected,
        ),
      ],
      SponsoredAdBanner(
        controller: ads,
        padding: const EdgeInsets.only(top: 12),
        onOpen: (ad) => openSponsoredAd(context, controller, ad),
      ),
      const SizedBox(height: 6),
      if (ready || catalog != null)
        PartnersResultsBar(
          // The server counts stores and a card is a partner, so the number
          // of partners is known only once the whole list is loaded.
          count: waiting || (ready && !directory.fullyLoaded)
              ? null
              : rows.length,
          sort: filters.sort,
          locating: locating,
          // Only the server sorts; the legacy list keeps its order.
          onSort: ready ? _showSort : null,
          onMap: () => _showMap(rows),
        ),
      const SizedBox(height: 6),
      if (waiting && directory.listFailed)
        PartnersErrorCard(
          key: const Key('partners-search-failed'),
          title: filters.text.trim().isEmpty
              ? JovxPartnersPageStrings.loadFailedTitle
              : JovxPartnerSearchStrings.failedTitle,
          message: JovxPartnerSearchStrings.failedMessage,
          loading: directory.loading,
          onRetry: directory.retry,
        )
      else if (waiting)
        const PartnersLoadingCard(key: Key('partners-search-loading'))
      else if (!ready &&
          catalog == null &&
          (controller.catalogLoading || controller.catalogError.isEmpty))
        const PartnersLoadingCard()
      else if (!ready && catalog == null)
        PartnersErrorCard(
          message: controller.catalogError,
          loading: controller.catalogLoading,
          onRetry: () => controller.loadCatalog(force: true),
        )
      // A favorites list may run empty while the server still has more.
      else if (rows.isEmpty && !(ready && directory.hasMore))
        _emptyState(),
    ];

    return ColoredBox(
      color: JovxColors.softWhite,
      child: Column(
        children: [
          // The member bar stays at the top; the page scrolls under it.
          const JovxMemberBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: NotificationListener<ScrollNotification>(
                onNotification: _scrolled,
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate(header),
                      ),
                    ),
                    if (!waiting && rows.isNotEmpty)
                      ..._partnerTierSlivers(rows),
                    if (ready && !waiting) _moreRow(),
                    const SliverToBoxAdapter(child: SizedBox(height: 110)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Under the last card: a small spinner while a page loads, a retry when it
  /// failed, nothing when everything is loaded.
  Widget _moreRow() {
    if (directory.moreFailed) {
      return SliverToBoxAdapter(
        child: _MoreFailed(onRetry: () => unawaited(directory.loadMore())),
      );
    }
    if (!directory.loadingMore) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return const SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.only(top: 16),
        child: Center(
          child: SizedBox.square(
            key: Key('partners-more-loading'),
            dimension: 26,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      ),
    );
  }

  double? _distanceOf(PartnerSummary partner) {
    if (!directory.ready) {
      return partnerDistanceKm(
        partner,
        latitude: controller.userLatitude,
        longitude: controller.userLongitude,
      );
    }
    return _entries[partner.id]?.distanceKm;
  }

  /// The partners grid, cut into one block per tier with a heading between
  /// them when the list comes grouped by tier (owner request 2026-12-13).
  List<Widget> _partnerTierSlivers(List<PartnerSummary> rows) {
    // Only the server's default order comes grouped by tier. The random list,
    // the nearest and the discount orders mix them: no headings there, and the
    // groups are not even computed.
    final groups = directory.ready && filters.isTierOrdered
        ? partnerTierGroups(rows, (partner) => _entries[partner.id]?.tier)
        : <PartnerTierGroup<PartnerSummary>>[];
    if (groups.length < 2) {
      return _partnerGridSlivers(rows, centerLast: !directory.hasMore);
    }
    // One card height for every block, so the tiers line up the same.
    final ratingLine = rows.any(
      (partner) => (_entries[partner.id]?.ratingCount ?? 0) > 0,
    );
    return [
      for (var i = 0; i < groups.length; i++) ...[
        SliverPadding(
          // The heading is a 48 high button, so it needs less room around.
          padding: EdgeInsets.fromLTRB(16, i == 0 ? 0 : 14, 16, 4),
          sliver: SliverToBoxAdapter(
            child: PartnersTierHeading(
              key: ValueKey('partners-tier-${groups[i].tier?.name ?? 'other'}'),
              tier: groups[i].tier,
              expanded: !_collapsed.contains(groups[i].tier),
              onToggle: () => _toggleTier(groups[i].tier),
            ),
          ),
        ),
        // A folded section builds no cards at all.
        if (!_collapsed.contains(groups[i].tier))
          ..._partnerGridSlivers(
            groups[i].rows,
            ratingLine: ratingLine,
            // Only the last section can still grow with the next page: a lone
            // last card would jump into its row when the page arrives.
            centerLast: i < groups.length - 1 || !directory.hasMore,
          ),
      ],
    ];
  }

  void _toggleTier(PartnerTier? tier) => setState(() {
    if (!_collapsed.remove(tier)) _collapsed.add(tier);
  });

  List<Widget> _partnerGridSlivers(
    List<PartnerSummary> rows, {
    bool? ratingLine,
    required bool centerLast,
  }) {
    final contentWidth = MediaQuery.sizeOf(context).width - 32;
    final columns = contentWidth < 305 ? 1 : 2;
    final hasCenteredLastCard = centerLast && columns == 2 && rows.length.isOdd;
    final gridCount = hasCenteredLastCard ? rows.length - 1 : rows.length;
    final cardWidth = JovxPartnerCard.widthFor(
      MediaQuery.sizeOf(context).width,
    );
    final scaler = MediaQuery.textScalerOf(context);
    // The grid has one height for all its cards. The rating line is added to
    // it only when some partner shown is rated; unrated cards then keep the
    // line empty, and a grid without ratings stays as it was.
    final withRatings =
        ratingLine ??
        rows.any((partner) => (_entries[partner.id]?.ratingCount ?? 0) > 0);
    final cardExtent = JovxPartnerCard.heightFor(
      cardWidth,
      scaler,
      ratingLine: withRatings,
    ).ceilToDouble();

    Widget partnerCard(PartnerSummary partner) {
      // The heart belongs to the Spring partner; a card without one has none.
      final springId = _entries[partner.id]?.partnerId;
      // Only the card's heart follows the favorites, not the whole page.
      return ListenableBuilder(
        listenable: favourites,
        builder: (context, _) => JovxPartnerCard(
          key: ValueKey<String>('partner-card-${partner.id}'),
          partner: partner,
          discountPercent: partner.discount,
          subtitle: partner.category.trim(),
          distanceKm: _distanceOf(partner),
          tier: _entries[partner.id]?.tier,
          ratingAverage: _entries[partner.id]?.ratingAverage,
          ratingCount: _entries[partner.id]?.ratingCount ?? 0,
          ratingLine: withRatings,
          favorite: springId == null
              ? null
              : partnerIsFavorite(favourites, springId),
          onFavoriteTap: springId == null
              ? null
              : partnerFavoriteAction(
                  context,
                  favourites,
                  springId,
                  onSignedOutTap: () => unawaited(
                    showGuestGateSheet(context, controller: controller),
                  ),
                  onChanged: (favourite) {
                    // Switched off inside the list of favorites: the card
                    // leaves it, as the Store's products do.
                    if (!favourite && mounted) {
                      directory.leaveFavourites(springId);
                    }
                  },
                ),
          onTap: () => _openPartner(partner),
        ),
      );
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          delegate: SliverChildBuilderDelegate(
            (context, index) => partnerCard(rows[index]),
            childCount: gridCount,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: cardExtent,
          ),
        ),
      ),
      if (hasCenteredLastCard)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Align(
              alignment: Alignment.center,
              child: SizedBox(
                width: cardWidth,
                height: cardExtent,
                child: partnerCard(rows.last),
              ),
            ),
          ),
        ),
    ];
  }

  /// The map of the stores. With the directory it is every store of the
  /// filters, asked for page by page when the sheet opens (the list on the page
  /// is only the pages loaded so far); without it (a server with no directory)
  /// the legacy partners' branches of [rows], the only places there are.
  void _showMap(List<PartnerSummary> rows) {
    final legacy = controller.catalog?.partners ?? const <PartnerSummary>[];
    final latitude = controller.userLatitude;
    final longitude = controller.userLongitude;
    final map = directory.ready
        ? PartnersMapController.reading(
            (cancelled) => loadAllDirectoryStores(
              directory.repository,
              filters: directory.filters,
              latitude: latitude,
              longitude: longitude,
              cancelled: cancelled,
            ),
          )
        : PartnersMapController.fixed(_legacyMapStores(rows));
    unawaited(
      showPartnersMap(
        context,
        map: map,
        title: JovxPartnersPageStrings.mapTitle,
        userLatitude: latitude,
        userLongitude: longitude,
        tiles: widget.mapTiles,
        onOpen: (store) {
          // The partner of the store, with all its stores the map knows.
          for (final entry in directoryEntries(map.stores, legacy)) {
            if (entry.stores.any((item) => item.id == store.id)) {
              unawaited(_openPartner(entry.partner, entry: entry));
              return;
            }
          }
        },
      ),
    );
  }

  /// The old catalog's branches that have coordinates, as stores, for a server
  /// without a directory.
  static List<DirectoryStore> _legacyMapStores(List<PartnerSummary> rows) => [
    for (final partner in rows)
      for (final (index, branch) in partner.branches.indexed)
        if (validCoordinates(branch.latitude, branch.longitude))
          DirectoryStore(
            id: branch.id.isNotEmpty ? branch.id : '${partner.id}#$index',
            name: partner.name,
            category: partner.category,
            discountPercent: partner.discount,
            cityName: branch.city,
            addressName: branch.address,
            latitude: branch.latitude,
            longitude: branch.longitude,
          ),
  ];

  /// Opens [partner]; [entry] is its card when the member did not come from
  /// one of the shown cards (the map).
  Future<void> _openPartner(
    PartnerSummary partner, {
    DirectoryEntry? entry,
  }) async {
    entry ??= _entries[partner.id];
    final springId = entry?.partnerId;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerDetailsScreen(
          controller: controller,
          partner: partner,
          springPartnerId: springId,
          springStores: entry?.stores,
          tier: entry?.tier,
          userLatitude: controller.userLatitude,
          userLongitude: controller.userLongitude,
        ),
      ),
    );
    // The heart on the partner's own page may have been switched off.
    if (mounted &&
        springId != null &&
        favourites.loaded &&
        !favourites.isFavourite(springId)) {
      directory.leaveFavourites(springId);
    }
  }

  Widget _emptyState() {
    if (filters.favouritesOnly) {
      return const JovxEmptyState(
        icon: Icons.favorite_border_rounded,
        title: JovxPartnersPageStrings.favoritesEmptyTitle,
        subtitle: JovxPartnersPageStrings.favoritesEmptySubtitle,
      );
    }
    return const JovxEmptyState(
      icon: Icons.storefront_outlined,
      title: JovxPartnersPageStrings.emptyTitle,
      subtitle: JovxPartnersPageStrings.emptySubtitle,
    );
  }
}

List<PartnerSummary> _dedupePartners(List<PartnerSummary> rows) {
  final seenIds = <String>{};
  final seenNames = <String>{};
  final out = <PartnerSummary>[];

  for (final partner in rows) {
    final id = partner.id.trim();
    final key = partner.name
        .trim()
        .toLowerCase()
        .replaceAll('ـ', '')
        .replaceAll(RegExp(r'[ً-ٟ]'), '')
        .replaceAll(RegExp(r'[^؀-ۿa-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (id.isNotEmpty && !seenIds.add(id)) continue;
    if (key.isNotEmpty && !seenNames.add(key)) continue;
    out.add(partner);
  }
  return out;
}

/// The row under the cards when a later page failed: the message and a retry,
/// in the compact form of [JovxErrorState].
class _MoreFailed extends StatelessWidget {
  final VoidCallback onRetry;
  const _MoreFailed({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('partners-more-failed'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: JovxErrorState(
        layout: JovxErrorLayout.banner,
        message: JovxPartnersPageStrings.moreFailed,
        retryLabel: JovxPartnersPageStrings.retry,
        onRetry: onRetry,
      ),
    );
  }
}
