import 'dukan_coming_soon_card.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/widgets/jovx_v3_chrome.dart';
import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/network/jovx_api.dart';
import '../domain/store_models.dart';
import '../../grocery/presentation/grocery_store_screen.dart';
import '../../points/presentation/points_screen.dart';
import 'store_controller.dart';
import '../domain/store_search.dart';
import '../../notifications/presentation/notification_bell.dart';
import 'my_orders_entry_screen.dart';
import 'store_product_screen.dart';
import 'store_modern_widgets.dart';
import 'store_grid_layout.dart';
import 'store_member_gate.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class StoreScreen extends StatefulWidget {
  final JovxController controller;
  const StoreScreen({super.key, required this.controller});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final Stopwatch _screenWatch = Stopwatch();
  late final JovxStoreController store;
  final search = TextEditingController();
  String category = 'الكل';
  bool favoritesOnly = false;
  StoreFilterState filters = const StoreFilterState();
  Timer? searchDebounce;

  List<StoreProduct>? _memoProductsRef;
  Set<String>? _memoFavoritesRef;
  String _memoQuery = '';
  String _memoCategory = 'الكل';
  bool _memoFavoritesOnly = false;
  bool _memoInStockOnly = false;
  bool _memoDiscountedOnly = false;
  StoreSortMode _memoSort = StoreSortMode.recommended;
  List<StoreProduct> _memoFiltered = const [];

  List<StoreProduct>? _memoCatalogProductsRef;
  List<String> _memoCategories = const ['الكل'];

  @override
  void initState() {
    super.initState();
    _screenWatch.start();
    store = JovxStoreController.shared(app: widget.controller);
    Future.microtask(() async {
      await store.openCatalog();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      JovxPerformanceTelemetry.recordDuration(
        category: 'screen',
        name: 'store.first_frame',
        durationMs: _screenWatch.elapsedMilliseconds,
      );
    });
  }

  @override
  void dispose() {
    searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _requireLogin() =>
      requireStoreMemberLogin(context, widget.controller);

  void _onSearch(String value) {
    setState(() {});
    searchDebounce?.cancel();
    searchDebounce = Timer(const Duration(milliseconds: 650), () {
      store.trackSearch(value);
    });
  }

  void _ensureCatalogPresentationCache() {
    if (identical(_memoCatalogProductsRef, store.products)) return;
    _memoCatalogProductsRef = store.products;
    _memoCategories = <String>{
      'الكل',
      ...store.products.map((p) => p.category).where((c) => c.isNotEmpty),
    }.toList(growable: false);
  }

  List<StoreProduct> _filteredProducts() {
    final query = normalizeStoreSearch(search.text);
    final cacheHit = identical(_memoProductsRef, store.products) &&
        identical(_memoFavoritesRef, store.favorites) &&
        _memoQuery == query &&
        _memoCategory == category &&
        _memoFavoritesOnly == favoritesOnly &&
        _memoInStockOnly == filters.inStockOnly &&
        _memoDiscountedOnly == filters.discountedOnly &&
        _memoSort == filters.sort;
    if (cacheHit) return _memoFiltered;

    var rows = store.products.where((p) {
      if (category != 'الكل' && p.category != category) return false;
      if (favoritesOnly && !store.isFavorite(p.id)) return false;
      if (filters.inStockOnly && p.stock <= 0) return false;
      if (filters.discountedOnly && p.memberSaving <= 0) return false;
      if (query.isEmpty) return true;
      return matchesStoreSearch(
        '${p.name} ${p.seller} ${p.category} ${p.brand}', query,
      );
    }).toList();
    rows.sort((a, b) {
      switch (filters.sort) {
        case StoreSortMode.highestDiscount:
          return b.discountPercent.compareTo(a.discountPercent);
        case StoreSortMode.lowestPrice:
          return store.productPrice(a).compareTo(store.productPrice(b));
        case StoreSortMode.newestName:
          return a.name.compareTo(b.name);
        case StoreSortMode.recommended:
          if (a.featured != b.featured) return a.featured ? -1 : 1;
          if (a.discountPercent != b.discountPercent) {
            return b.discountPercent.compareTo(a.discountPercent);
          }
          return a.name.compareTo(b.name);
      }
    });

    _memoProductsRef = store.products;
    _memoFavoritesRef = store.favorites;
    _memoQuery = query;
    _memoCategory = category;
    _memoFavoritesOnly = favoritesOnly;
    _memoInStockOnly = filters.inStockOnly;
    _memoDiscountedOnly = filters.discountedOnly;
    _memoSort = filters.sort;
    _memoFiltered = List<StoreProduct>.unmodifiable(rows);
    return _memoFiltered;
  }

  Future<void> _toggleFavorite(StoreProduct product) async {
    if (!store.isMember) {
      await _requireLogin();
      return;
    }
    try {
      final favored = await store.toggleFavorite(product.id);
      if (!mounted) return;
      showJovxSnack(context, favored ? 'أضيف للمفضلة' : 'أزيل من المفضلة');
    } on JovxApiException catch (e) {
      if (!mounted) return;
      showJovxSnack(context, _storeError(e.code));
    }
  }

  Future<void> _openFilters() async {
    final result = await showStoreFilterSheet(context, initial: filters);
    if (result != null && mounted) setState(() => filters = result);
  }



  Future<void> _openOrders() async {
    if (!store.isMember) {
      await _requireLogin();
      return;
    }
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => MyOrdersEntryScreen(
      controller: store.app, initialOrderId: store.activeOrder?.backendId,
    )));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        _ensureCatalogPresentationCache();
        final categories = _memoCategories;
        if (!categories.contains(category)) category = 'الكل';
        final products = _filteredProducts();

        final top = <Widget>[
          _Header(
            notificationBell: NotificationBell(controller: widget.controller),
            filterCount: filters.activeCount,
            onFilter: _openFilters,
          ),
          const SizedBox(height: 8),
          const JovxV3PageIntro(
            title: 'المتجر',
            subtitle: 'تسوق من متاجر شركائنا بأسعار أعضاء JOVX',
          ),
          if (store.products.isNotEmpty) ...[
            const SizedBox(height: 10),
            JovxStoreSearchBar(
              controller: search,
              onChanged: _onSearch,
              favoritesOnly: favoritesOnly,
              onFavorite: () async {
                if (!store.isMember) {
                  await _requireLogin();
                  return;
                }
                await store.loadExtras();
                if (mounted) setState(() => favoritesOnly = !favoritesOnly);
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = categories[index];
                  return JovxStoreCategoryChip(
                    label: item,
                    selected: category == item,
                    onTap: () => setState(() => category = item),
                  );
                },
              ),
            ),
          ],
          ...[
            const SizedBox(height: 12),
            Builder(builder: (context) {
              final shortcuts = [
                DukanComingSoonCard(
                  onPressed: () async {
                    if (!store.isMember) {
                      await _requireLogin();
                      return;
                    }
                    if (!context.mounted) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const GroceryStoreScreen()),
                    );
                  },
                ),
                _StoreShortcut(
                  title: 'متجر النقاط',
                  subtitle: 'مكافآت تستبدلها بنقاطك',
                  background: const Color(0xFFFFE6AE),
                  foreground: const Color(0xFF49310A),
                  icon: Icons.stars_rounded,
                  onPressed: () async {
                    if (!store.isMember) {
                      await _requireLogin();
                      return;
                    }
                    if (!context.mounted) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PointsScreen(controller: widget.controller),
                      ),
                    );
                  },
                ),
              ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  shortcuts[0], const SizedBox(height: 12), shortcuts[1],
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _StoreShortcut(
                      title: 'طلباتي', subtitle: '', compact: true,
                      background: const Color(0xFFE1E5E7),
                      foreground: const Color(0xFF344047),
                      icon: Icons.receipt_long_outlined, onPressed: _openOrders,
                    )),
                  ]),
                ],
              );
            }),
          ],
          const SizedBox(height: 20),
          JovxStoreSectionTitle(
            eyebrow: 'شاهد المنتجات واشترِ من محل الشريك',
            title: 'منتجات الشركاء',
            trailing: store.loadingCatalog || store.catalogError.isNotEmpty
                ? null
                : '${products.length} نتيجة',
          ),
          if (store.loadingCatalog && store.products.isEmpty) ...[
            const SizedBox(height: 18),
            const JovxStoreSkeletonGrid(),
          ] else if (store.catalogError.isNotEmpty && store.products.isEmpty) ...[
            const SizedBox(height: 24),
            _MessageCard(
              icon: Icons.cloud_off_outlined,
              title: 'تعذر تحميل منتجات الشركاء',
              body: 'تحقق من الاتصال ثم أعد المحاولة.',
              action: 'إعادة المحاولة',
              onPressed: () => store.loadCatalog(force: true),
            ),
          ] else if (store.products.isEmpty) ...[
            const SizedBox(height: 18),
            const _EmptyCatalogCard(),
          ] else ...[
            const SizedBox(height: 20),
            if (favoritesOnly || search.text.trim().isNotEmpty)
              JovxStoreSectionTitle(
                eyebrow: 'منتجات الشركاء',
                title: favoritesOnly ? 'مفضلتي' : 'نتائج البحث',
              ),
            const SizedBox(height: 10),
            if (products.isEmpty)
              _MessageCard(
                icon: Icons.search_off,
                title: 'لا توجد نتائج',
                body: 'غيّر البحث أو التصنيف وحاول مرة ثانية.',
                action: 'مسح البحث والفلاتر',
                onPressed: () {
                  searchDebounce?.cancel();
                  setState(() {
                    search.clear();
                    category = 'الكل';
                    favoritesOnly = false;
                    filters = const StoreFilterState();
                  });
                },
              ),
          ],
        ];

        return RefreshIndicator(
          onRefresh: store.refreshAll,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                sliver: SliverList(delegate: SliverChildListDelegate(top)),
              ),
              if (store.products.isNotEmpty && products.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) => SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => JovxStoreProductCard(
                        product: products[index],
                        store: store,
                        onFavorite: _toggleFavorite,
                        onOpen: _openProduct,
                      ),
                      childCount: products.length,
                    ),
                    gridDelegate: storeProductGridDelegate(context, constraints.crossAxisExtent),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
          ),
        );
      },
    );
  }

  void _openProduct(StoreProduct product) {

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreProductScreen(
          store: store,
          productCode: product.id,
          onRequireLogin: _requireLogin,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Widget notificationBell;
  final int filterCount;
  final VoidCallback onFilter;
  const _Header({required this.notificationBell, required this.filterCount, required this.onFilter});

  @override
  Widget build(BuildContext context) => JovxV3BrandRow(
    start: Badge(
      isLabelVisible: filterCount > 0, label: Text('$filterCount'),
      child: _StoreHeaderAction(tooltip: 'فلترة وترتيب', onPressed: onFilter,
        icon: Icons.tune_rounded),
    ),
    end: SizedBox(width: 44, child: notificationBell),
  );
}

class _StoreHeaderAction extends StatelessWidget {
  final String tooltip;
  final VoidCallback onPressed;
  final IconData icon;

  const _StoreHeaderAction({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        splashRadius: 22,
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 24,
          color: JovxColors.evergreen,
        ),
      ),
    );
  }
}


class _StoreShortcut extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;
  final bool compact;

  const _StoreShortcut({required this.title, required this.subtitle,
    required this.icon, required this.background, required this.foreground,
    required this.onPressed, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final height = 108.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final symbol = Icon(icon, color: foreground, size: compact ? 28 : 30);
    return SizedBox(
      height: height,
      child: Material(
        color: background, borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topRight, end: Alignment.bottomLeft,
            colors: [Color.lerp(background, Colors.white, .15)!,
              background, Color.lerp(background, Colors.black, .09)!],
          )),
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 20, vertical: 12),
              child: compact ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [symbol, const SizedBox(height: 8),
                  Text(title, style: TextStyle(color: foreground, fontSize: 16, fontWeight: FontWeight.w800))],
              ) : Row(children: [
                Container(width: 54, height: 54,
                  decoration: BoxDecoration(color: foreground.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(18)),
                  child: Center(child: symbol)),
                const SizedBox(width: 16),
                Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: TextStyle(color: foreground, fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(subtitle, style: TextStyle(color: foreground, fontSize: 12, height: 1.4)),
                  ])),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 22, color: foreground),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCatalogCard extends StatelessWidget {
  const _EmptyCatalogCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: JovxColors.lightGray.withValues(alpha: .85)),
        boxShadow: [
          BoxShadow(
            color: JovxColors.evergreen.withValues(alpha: .045),
            blurRadius: 24,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: const BoxDecoration(
              color: JovxColors.mintSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 34,
              color: JovxColors.evergreen,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'نعمل على تجهيز تجربة التسوق',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: JovxColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'ستظهر المنتجات والتصنيفات هنا فور جاهزيتها، والخدمات الحالية تبقى متاحة.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: JovxColors.gray,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: JovxColors.warmSoft.withValues(alpha: .62),
              borderRadius: BorderRadius.circular(JovxRadii.pill),
            ),
            child: const Text(
              'الخدمات المتاحة مستمرة',
              style: TextStyle(
                color: JovxColors.evergreen,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onPressed;

  const _MessageCard({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.ml),
        child: Column(
          children: [
            Icon(icon, size: 38),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(body, textAlign: TextAlign.center),
            if (action != null && onPressed != null) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: onPressed, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}

String _storeError(String code) {
  const map = {
    'AUTH_REQUIRED': 'سجّل الدخول أولاً.',
    'PRODUCT_NOT_FOUND': 'المنتج لم يعد متاحًا.',
    'NETWORK_TIMEOUT': 'الاتصال بطيء. حاول مرة ثانية.',
    'NETWORK_ERROR': 'تعذر الاتصال. تحقق من الإنترنت وحاول مجددًا.',
  };
  return map[code] ?? 'تعذر تنفيذ العملية.';
}


