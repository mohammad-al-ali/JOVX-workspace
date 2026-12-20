import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/localization/jovx_store_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../ads/domain/sponsored_ads.dart';
import '../../ads/presentation/sponsored_ad_banner.dart';
import '../../ads/presentation/sponsored_ad_destination.dart';
import '../../ads/presentation/sponsored_ads_controller.dart';
import '../../home/domain/home_offer.dart';
import '../../partners/presentation/widgets/partners_tier_sections.dart';
import '../../points_store/presentation/points_store_screen.dart';
import '../data/store_products_repository.dart';
import '../domain/store_catalog.dart';
import '../domain/store_sections.dart';
import 'product_sheet_launcher.dart';
import 'store_grid_layout.dart';
import '../../auth/presentation/guest_gate.dart';
import 'store_modern_widgets.dart';
import 'store_partner_destination.dart';
import 'store_products_controller.dart';
import 'store_screen_widgets.dart';

/// The Store tab: the partners' products from the server, a page at a time.
///
/// The server searches, filters and orders (the opening order puts today's
/// featured gold partners first); the next page is asked for as the member
/// nears the end of what is shown. A product is bought at the partner's own
/// sale point, so a tap opens its details, not a cart.
///
/// A signed-in member marks favourites with the heart on a card and narrows
/// the list to them with the heart beside the search box; the server keeps
/// them. A guest who taps a heart is asked to sign in.
///
/// A category chosen with nothing else narrowing the list shows its products
/// in sections, one per partner, the server's order (owner decision
/// 2026-12-15): each section is a heading that folds, up to six products in
/// the same grid and card as the flat list, and «عرض الكل» (when the partner
/// has more) that opens the partner's page.
///
/// In the shell's tabs the page goes back to its original state when its tab
/// is left: no search text, every category, no filter, the default order, at
/// the top (owner decision 2026-12-15). Opening a product or a page on top of
/// it changes nothing.
class StoreScreen extends StatefulWidget {
  /// Set to true to open the Store on every product ordered by the biggest
  /// discount (Home's "view all" under "biggest discounts"). Clears the
  /// search, category and other filters. The page turns it back to false
  /// once done.
  static final biggestDiscountRequest = ValueNotifier<bool>(false);

  /// Asks the Store to open on the biggest discounts. The caller then selects
  /// the Store tab: Home's "view all" and the push action `offers` do both.
  static void requestBiggestDiscount() => biggestDiscountRequest.value = true;

  final JovxController controller;

  /// The product list; the screen makes and owns one when none is given.
  final StoreProductsController? products;

  /// The tab shown now, when the page sits in the shell's tabs. The page goes
  /// back to its original state when this leaves [tabIndex]; a page opened
  /// over it does not change it. Null: the page is not in tabs and never
  /// resets itself.
  final ValueListenable<int>? activeTab;

  /// The index of the Store tab in [activeTab]: the shell passes its
  /// `storeTabIndex`.
  final int tabIndex;

  /// Opens a partner's page from its section's «عرض الكل»; replaced in tests.
  final void Function(BuildContext context, StoreSection section)? openPartner;

  /// The points store page the «متجر النقاط» card opens; replaced in tests.
  final Widget Function(BuildContext context)? pointsStorePage;

  const StoreScreen({
    super.key,
    required this.controller,
    this.products,
    this.activeTab,
    this.tabIndex = 2,
    this.openPartner,
    this.pointsStorePage,
  });

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  /// How close to the end of the list the next page is asked for.
  static const _loadAheadPixels = 700.0;
  static const _searchPause = Duration(milliseconds: 450);

  final Stopwatch _screenWatch = Stopwatch();
  late final StoreProductsController store =
      widget.products ??
      StoreProductsController(
        source: StoreProductsRepository(
          signedIn: () => widget.controller.loggedIn,
        ),
      );
  late bool _signedIn = widget.controller.loggedIn;
  final search = TextEditingController();
  final scroll = ScrollController();
  final ads = SponsoredAdsController(AdSlot.storeTop);
  Timer? searchDebounce;

  /// Whether the page's tab was the shown one at the last change.
  late bool _tabShown;

  bool get _isTabShown =>
      widget.activeTab == null || widget.activeTab!.value == widget.tabIndex;

  @override
  void initState() {
    super.initState();
    _screenWatch.start();
    _tabShown = _isTabShown;
    widget.activeTab?.addListener(_tabChanged);
    scroll.addListener(_loadMoreNearTheEnd);
    widget.controller.addListener(_onAccountChanged);
    unawaited(ads.load());
    unawaited(store.open());
    StoreScreen.biggestDiscountRequest.addListener(_requests);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      JovxPerformanceTelemetry.recordDuration(
        category: 'screen',
        name: 'store.first_frame',
        durationMs: _screenWatch.elapsedMilliseconds,
      );
      // A request made before the page was first built.
      _requests();
    });
  }

  /// Puts the page at the top with no search text and no search on its way.
  void _resetPage() {
    searchDebounce?.cancel();
    search.clear();
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {});
  }

  /// Home's request: every product, biggest discount first. It is answered at
  /// once, also while the page is parked in another tab, so the tab switch
  /// that comes with it finds the requested state already there (the page
  /// resets only when it is left, never when it is entered).
  void _requests() {
    final request = StoreScreen.biggestDiscountRequest;
    if (!mounted || !request.value) return;
    request.value = false;
    _resetPage();
    unawaited(store.show(const StoreQuery(order: StoreOrder.biggestDiscount)));
  }

  /// The page leaving its tab: back to the original state (no search text,
  /// every category, no filter, the default order, at the top), so the member
  /// finds it so when coming back. Nothing is asked of the server then; coming
  /// back after more than five seconds asks for the list again.
  void _tabChanged() {
    final shown = _isTabShown;
    final left = _tabShown && !shown;
    final entered = !_tabShown && shown;
    _tabShown = shown;
    if (!mounted) return;
    if (left) {
      _resetPage();
      store.leave();
    } else if (entered) {
      unawaited(store.resume());
    }
  }

  @override
  void didUpdateWidget(covariant StoreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeTab != widget.activeTab) {
      oldWidget.activeTab?.removeListener(_tabChanged);
      widget.activeTab?.addListener(_tabChanged);
      _tabShown = _isTabShown;
    }
  }

  @override
  void dispose() {
    widget.activeTab?.removeListener(_tabChanged);
    StoreScreen.biggestDiscountRequest.removeListener(_requests);
    searchDebounce?.cancel();
    widget.controller.removeListener(_onAccountChanged);
    scroll.dispose();
    ads.dispose();
    search.dispose();
    if (widget.products == null) store.dispose();
    super.dispose();
  }

  /// Signing in or out changes the list: with the account's favourites, or
  /// the public one without them.
  void _onAccountChanged() {
    final signedIn = widget.controller.loggedIn;
    if (signedIn == _signedIn) return;
    _signedIn = signedIn;
    if (!signedIn && store.query.favoritesOnly) {
      unawaited(
        store.show(store.query.withFavoritesOnly(false), accountChanged: true),
      );
    } else {
      unawaited(store.refresh(accountChanged: true));
    }
  }

  /// Asks for the next page once the member is near the end of what is shown.
  /// A page that failed waits for the member's retry instead.
  void _loadMoreNearTheEnd() {
    if (!scroll.hasClients || !store.hasMore || store.loading || store.failed) {
      return;
    }
    if (scroll.position.extentAfter < _loadAheadPixels) {
      unawaited(store.loadMore());
    }
  }

  void _onSearch(String value) {
    setState(() {}); // The clear button follows the text.
    searchDebounce?.cancel();
    if (value.trim().isEmpty) {
      unawaited(store.show(store.query.withText('')));
      return;
    }
    searchDebounce = Timer(
      _searchPause,
      () => unawaited(store.show(store.query.withText(value))),
    );
  }

  Future<void> _openFilters() async {
    final query = store.query;
    final picked = await showStoreFilterSheet(
      context,
      initial: StoreFilterState(
        inStockOnly: query.inStockOnly,
        order: query.order,
      ),
    );
    if (picked == null || !mounted) return;
    unawaited(
      store.show(
        store.query.withFilters(
          inStockOnly: picked.inStockOnly,
          order: picked.order,
        ),
      ),
    );
  }

  void _clearSearchAndFilters() {
    searchDebounce?.cancel();
    setState(search.clear);
    unawaited(store.show(const StoreQuery()));
  }

  /// Open to everyone: a visitor and a family member see the products, and the
  /// server refuses the reservation, so there is no gate at the entrance.
  Future<void> _openPointsStore() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            widget.pointsStorePage?.call(context) ??
            PointsStoreScreen(controller: widget.controller),
      ),
    );
  }

  void _openPartner(StoreSection section) =>
      (widget.openPartner ?? _openStorePartner)(context, section);

  void _openStorePartner(BuildContext context, StoreSection section) =>
      openStorePartner(context, widget.controller, section);

  void _openProduct(HomeOffer product) =>
      showProductSheet(context, product, controller: widget.controller);

  Future<void> _toggleFavoritesOnly() async {
    if (!requireMemberOrGate(context, widget.controller)) return;
    unawaited(
      store.show(store.query.withFavoritesOnly(!store.query.favoritesOnly)),
    );
  }

  Future<void> _toggleFavorite(HomeOffer product) async {
    if (!requireMemberOrGate(context, widget.controller)) return;
    try {
      final favorite = await store.toggleFavorite(product.id);
      if (favorite == null || !mounted) return;
      showJovxSnack(
        context,
        favorite
            ? JovxStoreStrings.favoriteAdded
            : JovxStoreStrings.favoriteRemoved,
      );
    } catch (error) {
      if (!mounted) return;
      final gone =
          error is JovxApiException && error.code == 'PRODUCT_NOT_FOUND';
      showJovxSnack(
        context,
        gone
            ? JovxStoreStrings.favoriteProductGone
            : JovxStoreStrings.favoriteFailed,
      );
    }
  }

  Widget _productGrid(List<HomeOffer> products) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) => SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (context, index) => JovxStoreProductCard(
            product: products[index],
            onOpen: () => _openProduct(products[index]),
            favorite: store.isFavorite(products[index].id),
            onFavorite: () => _toggleFavorite(products[index]),
          ),
          childCount: products.length,
        ),
        gridDelegate: storeProductGridDelegate(
          context,
          constraints.crossAxisExtent,
        ),
      ),
    ),
  );

  /// One partner's part of a category tab: its heading, which folds the
  /// products, then the products, then «عرض الكل» when it has more.
  List<Widget> _sectionSlivers(StoreSection section) {
    final id = section.partnerId;
    final expanded = !store.isCollapsed(id);
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        sliver: SliverToBoxAdapter(
          child: PartnersTierHeading(
            key: ValueKey('store-section-$id'),
            toggleKey: ValueKey('store-section-toggle-$id'),
            arrowKey: ValueKey('store-section-arrow-$id'),
            tier: section.tier,
            title: section.partnerName,
            detail: JovxStoreStrings.sectionProducts(section.productCount),
            markRegular: false,
            expanded: expanded,
            onToggle: () => store.toggleSection(id),
          ),
        ),
      ),
      if (expanded) _productGrid(section.products),
      if (expanded && section.hasMore)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: ValueKey('store-section-all-$id'),
                style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => _openPartner(section),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text(JovxStoreStrings.sectionViewAll),
              ),
            ),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final products = store.products;
      final query = store.query;
      final empty = store.shownEmpty;
      // A page shorter than the screen leaves nothing to scroll: ask on.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadMoreNearTheEnd();
      });

      final top = <Widget>[
        JovxStoreSearchBar(
          controller: search,
          onChanged: _onSearch,
          filterCount:
              (query.inStockOnly ? 1 : 0) +
              (query.order == StoreOrder.recommended ? 0 : 1),
          onFilter: _openFilters,
          favoritesOnly: query.favoritesOnly,
          onFavorites: _toggleFavoritesOnly,
        ),
        if (store.categories.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: store.categories.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = index == 0
                    ? null
                    : store.categories[index - 1];
                return JovxStoreCategoryChip(
                  key: ValueKey('store-category-${category?.id ?? 'all'}'),
                  label: category?.name ?? JovxStoreStrings.allCategories,
                  selected: query.categoryId == category?.id,
                  onTap: () => unawaited(
                    store.show(store.query.withCategory(category?.id)),
                  ),
                );
              },
            ),
          ),
        ],
        SponsoredAdBanner(
          controller: ads,
          padding: const EdgeInsets.only(top: 12),
          onOpen: (ad) => openSponsoredAd(context, widget.controller, ad),
        ),
        const SizedBox(height: 12),
        StoreShortcutCard(
          title: JovxStoreStrings.pointsStoreTitle,
          subtitle: JovxStoreStrings.pointsStoreBody,
          background: const Color(0xFFFFE6AE),
          foreground: const Color(0xFF49310A),
          icon: Icons.stars_rounded,
          onPressed: _openPointsStore,
        ),
        if (store.waitingForFirstPage) ...[
          const SizedBox(height: 18),
          const JovxStoreSkeletonGrid(),
        ] else if (empty && store.failed) ...[
          const SizedBox(height: 24),
          StoreMessageCard(
            icon: Icons.cloud_off_outlined,
            title: JovxStoreStrings.loadFailedTitle,
            body: JovxStoreStrings.loadFailedBody,
            action: JovxStoreStrings.retry,
            onPressed: store.loadMore,
          ),
        ] else if (empty &&
            query.favoritesOnly &&
            !query.withFavoritesOnly(false).narrowed) ...[
          const SizedBox(height: 20),
          StoreMessageCard(
            key: const Key('store-favorites-empty'),
            icon: Icons.favorite_border_rounded,
            title: JovxStoreStrings.favoritesEmptyTitle,
            body: JovxStoreStrings.favoritesEmptyBody,
            action: JovxStoreStrings.showAllProducts,
            onPressed: _clearSearchAndFilters,
          ),
        ] else if (empty && query.narrowed) ...[
          const SizedBox(height: 20),
          StoreMessageCard(
            icon: Icons.search_off,
            title: JovxStoreStrings.noResultsTitle,
            body: JovxStoreStrings.noResultsBody,
            action: JovxStoreStrings.clearSearchAndFilters,
            onPressed: _clearSearchAndFilters,
          ),
        ] else if (empty) ...[
          const SizedBox(height: 18),
          const StoreEmptyCatalogCard(),
        ] else ...[
          const SizedBox(height: 20),
          if (query.favoritesOnly || query.text.isNotEmpty)
            JovxStoreSectionTitle(
              eyebrow: JovxStoreStrings.partnerProducts,
              title: query.favoritesOnly
                  ? JovxStoreStrings.myFavorites
                  : JovxStoreStrings.searchResults,
            ),
          const SizedBox(height: 10),
        ],
      ];

      return Column(
        children: [
          const JovxMemberBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => Future.wait([store.refresh(), ads.load()]),
              child: CustomScrollView(
                controller: scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                    sliver: SliverList(delegate: SliverChildListDelegate(top)),
                  ),
                  if (!empty && store.showsSections)
                    for (final section in store.sections)
                      ..._sectionSlivers(section)
                  else if (!empty)
                    _productGrid(products),
                  // The list asked again after a long time away is on its way while
                  // the old one shows: that is no "more" row.
                  if (!empty &&
                      ((store.loading && !store.refreshing) || store.failed))
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Center(
                          child: store.failed
                              ? TextButton.icon(
                                  key: const Key('store-more-retry'),
                                  onPressed: store.loadMore,
                                  icon: const Icon(Icons.refresh),
                                  label: const Text(
                                    JovxStoreStrings.moreFailed,
                                  ),
                                )
                              : const SizedBox.square(
                                  key: Key('store-more-loading'),
                                  dimension: 26,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 110)),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
