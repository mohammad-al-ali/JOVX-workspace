import 'dart:async';

import '../../../core/location/jovx_location.dart';
import '../../notifications/presentation/notification_bell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/network/jovx_image_headers.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_motion.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_media_frame.dart';
import '../../../core/widgets/jovx_v3_chrome.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../ads/data/ads_repository.dart';
import '../../ads/presentation/ad_widgets.dart';
import '../../catalog/data/catalog_repository.dart';
import '../data/partner_directory_repository.dart';
import '../domain/partner_directory.dart';
import '../domain/partner_experience_utils.dart';
import 'partner_directory_controller.dart';
import 'partner_details_screen.dart';
import 'partner_cover_template.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_empty_state.dart';

class PartnersScreen extends StatefulWidget {
  final JovxController controller;
  final bool listenToController;

  /// The Spring stores directory; tests pass their own.
  final PartnerDirectoryRepository? directoryRepository;

  const PartnersScreen({
    super.key,
    required this.controller,
    this.listenToController = true,
    this.directoryRepository,
  });

  @override
  State<PartnersScreen> createState() => _PartnersScreenState();
}

class _PartnersScreenState extends State<PartnersScreen> {
  final Stopwatch _screenWatch = Stopwatch();
  final search = TextEditingController();
  late final AdsRepository adsRepository;

  PartnerSmartFilter filter = PartnerSmartFilter.all;
  String category = 'الكل';

  /// The "featured" chip: gold, silver and bronze partners only.
  static const _featuredCategory = '__featured__';

  late final PartnerDirectoryController directory = PartnerDirectoryController(
    widget.directoryRepository ?? const SpringPartnerDirectoryRepository(),
  )..addListener(_directoryChanged);

  void _directoryChanged() {
    if (mounted) setState(() {});
  }

  void _loadDirectory() {
    unawaited(
      directory.load(
        latitude: controller.userLatitude,
        longitude: controller.userLongitude,
      ),
    );
  }
  bool locating = false;
  bool openNowOnly = false;

  JovxController get controller => widget.controller;

  static const _categories = <_PartnerCategorySpec>[
    _PartnerCategorySpec('الكل', Icons.grid_view_rounded, 'الكل'),
    _PartnerCategorySpec('الطعام', Icons.restaurant_rounded, 'الطعام'),
    _PartnerCategorySpec('الهواتف', Icons.smartphone_rounded, 'الهواتف'),
    _PartnerCategorySpec('الصحة', Icons.health_and_safety_rounded, 'الصحة'),
    _PartnerCategorySpec('الجمال', Icons.spa_rounded, 'الجمال'),
    _PartnerCategorySpec('التعليم', Icons.school_rounded, 'التعليم'),
    _PartnerCategorySpec('الترفيه', Icons.sports_esports_rounded, 'الترفيه'),
    _PartnerCategorySpec('التسوق', Icons.shopping_bag_rounded, 'التسوق'),
    _PartnerCategorySpec('الخدمات', Icons.handyman_rounded, 'الخدمات'),
  ];

  @override
  void initState() {
    super.initState();
    _screenWatch.start();
    adsRepository = AdsRepository(sessions: widget.controller.sessions);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      JovxPerformanceTelemetry.recordDuration(
        category: 'screen',
        name: 'partners.first_frame',
        durationMs: _screenWatch.elapsedMilliseconds,
      );
      if (mounted) {
        _loadInitial();
        _loadDirectory();
      }
    });
  }

  @override
  void dispose() {
    directory.dispose();
    search.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final stopwatch = Stopwatch()..start();
    try {
      await Future.wait([
        controller.loadCatalog(),
        if (controller.loggedIn) controller.loadExperience(),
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

  Future<void> _refresh() async {
    await Future.wait([
      controller.loadCatalog(force: true),
      if (controller.loggedIn) controller.loadExperience(force: true),
      directory.load(
        latitude: controller.userLatitude,
        longitude: controller.userLongitude,
      ),
    ]);
  }

  Future<void> locate() async {
    if (locating) return;
    setState(() => locating = true);

    try {
      final position = await locateJovx();
      if (!mounted) return;
      await controller.saveLocalLocation(position.latitude, position.longitude, remember: controller.rememberLocalLocation);
      if (mounted && directory.ready) _loadDirectory();
    } catch (error) {
      if (mounted) showJovxLocationError(context, error);
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> _setFilter(PartnerSmartFilter next) async {
    if (next == PartnerSmartFilter.favorites && !controller.loggedIn) {
      showJovxSnack(context, 'سجّل دخولك حتى تعرض المفضلة.');
      return;
    }

    setState(() => filter = next);
    if (next == PartnerSmartFilter.nearby && !controller.hasLocalLocation) {
      await locate();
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
        !directory.loadedFor(controller.userLatitude, controller.userLongitude)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadDirectory();
      });
    }

    final entries = directory.ready
        ? directoryEntries(directory.stores, legacy)
        : const <DirectoryEntry>[];
    _entries = {for (final entry in entries) entry.partner.id: entry};
    final source = directory.ready
        ? entries.map((entry) => entry.partner).toList()
        : _dedupePartners(legacy);
    final favorites = controller.experience?.favorites ?? <String>{};
    final featured = category == _featuredCategory;

    var rows = partnerDiscoveryRows(
      source: source,
      filter: filter,
      favorites: favorites,
      query: search.text,
      category: featured ? 'الكل' : category,
      latitude: controller.userLatitude,
      longitude: controller.userLongitude,
    );
    if (directory.ready) rows = _directoryOrder(source, rows, featured);
    if (openNowOnly) {
      rows = rows.where((partner) => partnerOpenStatus(partner).open == true).toList();
    }
    rows = _dedupePartners(rows);
    final hasFeatured = entries.any((entry) => entry.tier != null);
    final needsLocation = directory.ready &&
        !controller.hasLocalLocation &&
        directory.stores.any((store) => store.latitude != null);

    final headerChildren = <Widget>[
      _topHeader(),
      const SizedBox(height: 10),
      _searchField(),
      const SizedBox(height: 10),
      _categoryRail(source, showFeatured: hasFeatured),
      if (needsLocation) ...[
        const SizedBox(height: 10),
        _nearbyPermissionCard(),
      ],
      if (controller.loggedIn && catalog != null) ...[
        const SizedBox(height: 12),
        JovxAdSlot(
          repository: adsRepository,
          placement: 'partners_sponsored',
          category: category == 'الكل' ? '' : category,
          partners: catalog.partners,
          compact: true,
          onPartnerTap: _openPartner,
        ),
      ],
      const SizedBox(height: 14),
      if (directory.ready) ...[
        if (rows.isEmpty) _emptyState(),
      ] else if (catalog == null &&
          (controller.catalogLoading || controller.catalogError.isEmpty))
        const _LoadingCard()
      else if (catalog == null)
        _CatalogErrorCard(
          message: controller.catalogError,
          loading: controller.catalogLoading,
          onRetry: () => controller.loadCatalog(force: true),
        )
      else if (rows.isEmpty)
        _emptyState(),
    ];

    return ColoredBox(
      color: JovxColors.softWhite,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate(headerChildren),
              ),
            ),
            if ((catalog != null || directory.ready) && rows.isNotEmpty)
              ..._partnerGridSlivers(rows),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }

  Map<String, DirectoryEntry> _entries = const {};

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

  bool _isFeatured(PartnerSummary partner) => _entries[partner.id]?.tier != null;

  /// With the directory, the server's order stands (gold, silver, bronze, then
  /// regular); "nearest" follows the server's distances and "biggest discount"
  /// keeps the local sort.
  List<PartnerSummary> _directoryOrder(
    List<PartnerSummary> source,
    List<PartnerSummary> matching,
    bool featuredOnly,
  ) {
    if (filter == PartnerSmartFilter.discount) {
      return [
        for (final partner in matching)
          if (!featuredOnly || _isFeatured(partner)) partner,
      ];
    }
    final keep = {for (final partner in matching) partner.id};
    final rows = [
      for (final partner in source)
        if (keep.contains(partner.id) && (!featuredOnly || _isFeatured(partner)))
          partner,
    ];
    if (filter == PartnerSmartFilter.nearby) {
      final order = {for (var i = 0; i < rows.length; i++) rows[i].id: i};
      rows.sort((a, b) {
        final da = _distanceOf(a), db = _distanceOf(b);
        if (da != null && db != null) return da.compareTo(db);
        if (da != null) return -1;
        if (db != null) return 1;
        return order[a.id]!.compareTo(order[b.id]!);
      });
    }
    return rows;
  }

  Widget _topHeader() {
    return Column(
      children: [
        const SizedBox(height: 2),
        JovxV3BrandRow(
          start: JovxV3CircleAction(
            tooltip: 'فلترة الشركاء', onPressed: _showFilterSheet,
            child: Badge(isLabelVisible: _activeFilterCount > 0,
              label: Text('$_activeFilterCount'), child: const Icon(Icons.tune_rounded)),
          ),
          end: NotificationBell(controller: controller),
        ),
      ],
    );
  }

  Widget _searchField() {
    return TextField(
      controller: search,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'ابحث عن شريك أو خدمة...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: search.text.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  search.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: JovxColors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JovxRadii.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JovxRadii.md),
          borderSide: const BorderSide(color: JovxColors.lightGray),
        ),
      ),
    );
  }

  Widget _categoryRail(List<PartnerSummary> source, {required bool showFeatured}) {
    // "Featured" sits right after "all", only when the server has such partners.
    final items = [
      _categories.first,
      if (showFeatured)
        const _PartnerCategorySpec(
          'مميزون',
          Icons.workspace_premium_rounded,
          _featuredCategory,
        ),
      ..._categories.skip(1),
    ];
    if (!showFeatured && category == _featuredCategory) category = 'الكل';
    return SizedBox(
      height: 26 + MediaQuery.textScalerOf(context).scale(12),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final item = items[index];
          final selected = category == item.value;
          final count = item.value == 'الكل' || item.value == _featuredCategory
              ? source.length
              : source.where((p) => normalizePartnerCategory(p.category) == item.value).length;
          final empty = count == 0 && item.value != 'الكل';

          return AnimatedOpacity(
            duration: JovxMotionSpec.fast,
            opacity: empty ? .45 : 1,
            child: Material(
              color: selected ? JovxColors.evergreen : JovxColors.white,
              borderRadius: BorderRadius.circular(JovxRadii.pill),
              child: InkWell(
                onTap: empty ? null : () => setState(() => category = item.value),
                borderRadius: BorderRadius.circular(JovxRadii.pill),
                child: AnimatedContainer(
                  duration: JovxMotionSpec.normal,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                    border: Border.all(
                      color: selected ? JovxColors.evergreen : JovxColors.lightGray,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: 16,
                        color: selected ? Colors.white : JovxColors.emerald,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: selected ? Colors.white : JovxColors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  int get _activeFilterCount =>
      (openNowOnly ? 1 : 0) +
      (filter == PartnerSmartFilter.favorites ? 1 : 0);

  // Retained for the upcoming combined map/sort toolbar.
  // ignore: unused_element
  Widget _toolbar(List<PartnerSummary> rows) {
    return Row(
      children: [
        Expanded(
          child: _ToolButton(
            icon: Icons.map_outlined,
            label: 'الخريطة',
            onTap: () => _showMap(rows),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _ToolButton(
            icon: Icons.swap_vert_rounded,
            label: _sortLabel(),
            onTap: _showSortSheet,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ToolButton(
            icon: Icons.tune_rounded,
            label: _activeFilterCount > 0
                ? 'فلتر ${_activeFilterCount}'
                : 'فلتر',
            onTap: _showFilterSheet,
          ),
        ),
      ],
    );
  }

  String _sortLabel() => switch (filter) {
        PartnerSmartFilter.discount => 'أعلى خصم',
        PartnerSmartFilter.nearby => 'الأقرب',
        PartnerSmartFilter.favorites => 'المفضلة',
        _ => 'الأنسب لك',
      };

  Future<void> _showSortSheet() async {
    final next = await showModalBottomSheet<PartnerSmartFilter>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'ترتيب الشركاء',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              _SortTile(
                title: 'الأنسب لك',
                icon: Icons.auto_awesome_rounded,
                selected: filter == PartnerSmartFilter.all,
                value: PartnerSmartFilter.all,
              ),
              _SortTile(
                title: 'الأقرب',
                icon: Icons.near_me_outlined,
                selected: filter == PartnerSmartFilter.nearby,
                value: PartnerSmartFilter.nearby,
              ),
              _SortTile(
                title: 'أعلى خصم',
                icon: Icons.percent_rounded,
                selected: filter == PartnerSmartFilter.discount,
                value: PartnerSmartFilter.discount,
              ),
            ],
          ),
        ),
      ),
    );

    if (next != null) await _setFilter(next);
  }

  Future<void> _showFilterSheet() async {
    var localOpen = openNowOnly;
    var localFavorites = filter == PartnerSmartFilter.favorites;

    final result = await showModalBottomSheet<_FilterResult>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'فلترة النتائج',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: localOpen,
                  onChanged: (v) => setLocalState(() => localOpen = v),
                  title: const Text('مفتوح الآن'),
                  secondary: const Icon(Icons.schedule_rounded),
                ),
                if (controller.loggedIn)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: localFavorites,
                    onChanged: (v) => setLocalState(() => localFavorites = v),
                    title: const Text('المفضلة فقط'),
                    secondary: const Icon(Icons.favorite_border_rounded),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    _FilterResult(localOpen, localFavorites),
                  ),
                  child: const Text('تطبيق'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (result == null) return;
    setState(() {
      openNowOnly = result.openNow;
      if (result.favoritesOnly) {
        filter = PartnerSmartFilter.favorites;
      } else if (filter == PartnerSmartFilter.favorites) {
        filter = PartnerSmartFilter.all;
      }
    });
  }

  /// Shown while the directory could show distances but has no location.
  Widget _nearbyPermissionCard() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: JovxColors.mintSoft,
        borderRadius: BorderRadius.circular(JovxRadii.md),
      ),
      child: Row(
        children: [
          const Icon(Icons.near_me_outlined, color: JovxColors.emerald),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'فعّل موقعك حتى نرتب الشركاء حسب المسافة.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(
            onPressed: locating ? null : locate,
            child: const Text('تفعيل'),
          ),
        ],
      ),
    );
  }

  List<Widget> _partnerGridSlivers(List<PartnerSummary> rows) {
    final contentWidth = MediaQuery.sizeOf(context).width - 32;
    final columns = contentWidth < 305 ? 1 : 2;
    final hasCenteredLastCard = columns == 2 && rows.length.isOdd;
    final gridCount = hasCenteredLastCard ? rows.length - 1 : rows.length;
    final cardWidth = columns == 1 ? contentWidth : (contentWidth - 10) / 2;
    final scaler = MediaQuery.textScalerOf(context);
    final cardExtent = cardWidth / (4 / 3) +
        scaler.scale(16.2) * 1.15 * 2 + scaler.scale(12.7) * 1.05 +
        scaler.scale(9.5) + 45;

    Widget partnerCard(PartnerSummary partner) => _PartnerGridCard(
          key: ValueKey<String>('partner-card-${partner.id}'),
          controller: controller,
          partner: partner,
          distance: _distanceOf(partner),
          tier: _entries[partner.id]?.tier,
          onTap: () => _openPartner(partner),
        );

    final slivers = <Widget>[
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
    ];

    if (hasCenteredLastCard) {
      slivers.add(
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
      );
    }
    return slivers;
  }

  void _openPartner(PartnerSummary partner) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerDetailsScreen(
          controller: controller,
          partner: partner,
          userLatitude: controller.userLatitude,
          userLongitude: controller.userLongitude,
        ),
      ),
    );
  }

  Future<void> _showMap(List<PartnerSummary> rows) async {
    final points = <_PartnerMapPoint>[];
    for (final partner in rows) {
      for (final branch in partner.branches) {
        if (branch.latitude != null && branch.longitude != null) {
          points.add(
            _PartnerMapPoint(
              partner,
              branch,
              LatLng(branch.latitude!, branch.longitude!),
            ),
          );
        }
      }
    }

    if (points.isEmpty) {
      showJovxSnack(context, 'عناوين الخريطة غير مضافة لهؤلاء الشركاء بعد.');
      return;
    }

    final mapPoints = points.map((e) => e.point).toList();
    if (controller.userLatitude != null && controller.userLongitude != null) {
      mapPoints.add(LatLng(controller.userLatitude!, controller.userLongitude!));
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: .78,
        child: Scaffold(
          appBar: AppBar(title: const Text('شركاء JOVX على الخريطة')),
          body: FlutterMap(
            options: MapOptions(
              initialCameraFit: CameraFit.bounds(
                bounds: LatLngBounds.fromPoints(mapPoints),
                padding: const EdgeInsets.all(52),
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.jovx.app',
              ),
              MarkerLayer(
                markers: [
                  ...points.map(
                    (item) => Marker(
                      point: item.point,
                      width: 56,
                      height: 56,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          _openPartner(item.partner);
                        },
                        child: Container(
                          decoration: const BoxDecoration(
                            color: JovxColors.evergreen,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${_discount(item.partner.discount)}%',
                              style: const TextStyle(
                                color: JovxColors.warmAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (controller.userLatitude != null &&
                      controller.userLongitude != null)
                    Marker(
                      point: LatLng(
                        controller.userLatitude!,
                        controller.userLongitude!,
                      ),
                      width: 44,
                      height: 44,
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: JovxColors.info,
                        size: 34,
                      ),
                    ),
                ],
              ),
              const Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: EdgeInsets.all(5),
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Color(0xCCFFFFFF)),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      child: Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(fontSize: 9),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    if (filter == PartnerSmartFilter.favorites) {
      return const JovxEmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'المفضلة فاضية حالياً',
        subtitle: 'اضغط القلب على أي شريك حتى تحفظه هون.',
      );
    }

    return JovxEmptyState(
      icon: Icons.storefront_outlined,
      title: 'ما لقينا نتائج مطابقة',
      subtitle: category == 'الترفيه'
          ? 'فئة الترفيه جاهزة، ونضيف شركاءها قريباً.'
          : 'جرّب فئة ثانية أو امسح كلمات البحث.',
    );
  }
}

class _PartnerGridCard extends StatelessWidget {
  final JovxController controller;
  final PartnerSummary partner;
  final double? distance;
  final PartnerTier? tier;
  final VoidCallback onTap;

  const _PartnerGridCard({
    super.key,
    required this.controller,
    required this.partner,
    required this.distance,
    this.tier,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final favorite = controller.experience?.favorites.contains(partner.id) == true;

    return Material(
      color: JovxColors.white,
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: JovxColors.lightGray),
            borderRadius: BorderRadius.circular(JovxRadii.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              JovxMediaFrame(
                policy: JovxMediaPolicy.partnerCover,
                borderRadius: BorderRadius.zero,
                builder: (context, fit, alignment) => Stack(
                  fit: StackFit.expand,
                  children: [
                    _PartnerImage(
                      partner: partner,
                      fit: fit,
                      alignment: alignment,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x08000000), Color(0x4A000000)],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 9,
                      right: 9,
                      child: _DiscountBadge(partner: partner),
                    ),
                    if (tier != null)
                      Positioned(
                        bottom: 8,
                        right: 9,
                        child: _TierBadge(tier: tier!),
                      ),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: SizedBox.square(
                        dimension: JovxComponentMetrics.touchTarget,
                        child: Semantics(
                          button: true,
                          label: favorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
                          child: InkWell(
                            onTap: controller.loggedIn
                                ? () async {
                                    final ok = await controller.toggleFavorite(partner.id);
                                    if (!ok && context.mounted && controller.experienceError.isNotEmpty) {
                                      showJovxSnack(context, controller.experienceError);
                                    }
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(JovxRadii.pill),
                            child: Center(
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: JovxColors.mintSoft.withValues(alpha: .94),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: JovxColors.lightGray),
                                ),
                                child: Icon(
                                  favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  size: 17,
                                  color: JovxColors.evergreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(9, 9, 9, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              partner.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: JovxColors.ink,
                                fontSize: 16.2,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              partnerProfileSubtitle(partner),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: JovxColors.gray,
                                fontSize: 12.7,
                                height: 1.05,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      height: 20 + MediaQuery.textScalerOf(context).scale(9.5),
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: JovxColors.lightGray)),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            size: 11,
                            color: JovxColors.gray,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              distance == null ? 'المسافة غير محددة' : partnerDistanceText(distance!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9.5,
                                color: JovxColors.gray,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Gold, silver or bronze ribbon on a featured partner's picture.
class _TierBadge extends StatelessWidget {
  final PartnerTier tier;
  const _TierBadge({required this.tier});

  @override
  Widget build(BuildContext context) {
    final (label, fill, ink) = switch (tier) {
      PartnerTier.gold => ('ذهبي', const Color(0xFFE8C66B), const Color(0xFF4A3510)),
      PartnerTier.silver => ('فضي', const Color(0xFFDCE1E6), const Color(0xFF33404A)),
      PartnerTier.bronze => ('برونزي', const Color(0xFFE3B08A), const Color(0xFF4F2A12)),
    };
    return Container(
      key: ValueKey('partner-tier-${tier.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.workspace_premium_rounded, size: 13, color: ink),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _DiscountBadge extends StatelessWidget {
  final PartnerSummary partner;

  const _DiscountBadge({required this.partner});

  @override
  Widget build(BuildContext context) {
    final percent = '${_discount(partner.discount)}%';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: PartnerCoverTemplate.discountBackground(partner.name),
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Text(
        percent,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          color: PartnerCoverTemplate.discountForeground(partner.name),
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

class _PartnerImage extends StatelessWidget {
  final PartnerSummary partner;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  const _PartnerImage({
    required this.partner,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    if (partner.imageUrl.trim().isNotEmpty) {
      return JovxCachedNetworkImage(
        url: partner.imageUrl,
        headers: jovxImageHeaders(partner.imageUrl),
        fit: fit,
        alignment: alignment,
        filterQuality: FilterQuality.medium,
        cacheWidth: 520,
        networkWidth: 620,
        placeholderBuilder: _fallback,
        errorBuilder: _fallback,
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final icon = switch (partner.category) {
      'الطعام' => Icons.restaurant_rounded,
      'الهواتف' => Icons.smartphone_rounded,
      'الصحة' => Icons.health_and_safety_rounded,
      'الجمال' => Icons.spa_rounded,
      'التعليم' => Icons.school_rounded,
      'الترفيه' => Icons.sports_esports_rounded,
      'التسوق' => Icons.shopping_bag_rounded,
      'الخدمات' => Icons.handyman_rounded,
      _ => Icons.storefront_rounded,
    };

    return DecoratedBox(
      decoration: const BoxDecoration(color: JovxColors.mintSoft),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -18,
            bottom: -24,
            child: Icon(
              icon,
              size: 96,
              color: JovxColors.evergreen.withValues(alpha: .045),
            ),
          ),
          Center(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: JovxColors.evergreen,
                borderRadius: BorderRadius.circular(13),
                boxShadow: JovxShadows.softLift,
              ),
              child: Icon(icon, size: 21, color: JovxColors.warmAccent),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(40),
        foregroundColor: JovxColors.evergreen,
        backgroundColor: JovxColors.white,
        side: const BorderSide(color: JovxColors.lightGray),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JovxRadii.md),
        ),
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SortTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final PartnerSmartFilter value;

  const _SortTile({
    required this.title,
    required this.icon,
    required this.selected,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: selected
          ? const Icon(Icons.check_circle_rounded, color: JovxColors.emerald)
          : null,
      onTap: () => Navigator.pop(context, value),
    );
  }
}

// Retained for the upcoming compact location control.
// ignore: unused_element
class _LocationPill extends StatelessWidget {
  final bool locating;
  final bool enabled;
  final VoidCallback onTap;

  const _LocationPill({
    required this.locating,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: locating ? null : onTap,
      borderRadius: BorderRadius.circular(JovxRadii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: enabled ? JovxColors.mintSoft : JovxColors.white,
          borderRadius: BorderRadius.circular(JovxRadii.pill),
          border: Border.all(color: JovxColors.lightGray),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (locating)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(Icons.location_on_outlined, size: 16, color: JovxColors.emerald),
            const SizedBox(width: 4),
            Text(
              enabled ? 'موقعي' : 'الحسكة',
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Row(
          children: [
            Expanded(child: JovxSkeletonBar(height: 206, radius: 22)),
            SizedBox(width: 10),
            Expanded(child: JovxSkeletonBar(height: 206, radius: 22)),
          ],
        ),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: JovxSkeletonBar(height: 206, radius: 22)),
            SizedBox(width: 10),
            Expanded(child: JovxSkeletonBar(height: 206, radius: 22)),
          ],
        ),
      ],
    );
  }
}

class _CatalogErrorCard extends StatelessWidget {
  final String message;
  final bool loading;
  final VoidCallback onRetry;

  const _CatalogErrorCard({
    required this.message,
    required this.loading,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 36),
            const SizedBox(height: 10),
            const Text('تعذر تحميل الشركاء', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: loading ? null : onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartnerCategorySpec {
  final String label;
  final IconData icon;
  final String value;

  const _PartnerCategorySpec(this.label, this.icon, this.value);
}

class _FilterResult {
  final bool openNow;
  final bool favoritesOnly;

  const _FilterResult(this.openNow, this.favoritesOnly);
}

class _PartnerMapPoint {
  final PartnerSummary partner;
  final PartnerBranch branch;
  final LatLng point;

  const _PartnerMapPoint(this.partner, this.branch, this.point);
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
        .replaceAll(RegExp(r'[\u064B-\u065F]'), '')
        .replaceAll(RegExp(r'[^\u0600-\u06FFa-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (id.isNotEmpty && !seenIds.add(id)) continue;
    if (key.isNotEmpty && !seenNames.add(key)) continue;
    out.add(partner);
  }
  return out;
}


String _discount(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}
