import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/focus/admin_focus.dart';
import '../../core/access/admin_capabilities.dart';
import '../../core/access/admin_feature_visibility.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_section_chips.dart';
import '../partner_tiers/presentation/partner_tiers_screen.dart';
import '../points_store/presentation/points_store_screen.dart';
import '../points_store/presentation/points_store_strings.dart';
import '../store_categories/presentation/store_categories_screen.dart';
import '../store_categories/presentation/store_categories_strings.dart';
import '../partners/partners_screen.dart';
import '../store/store_admin_screen.dart';
import '../grocery/grocery_admin_screen.dart';
import '../ads/ads_admin_screen.dart';
import '../daily_rewards/daily_rewards_admin_screen.dart';
import '../points/points_control_screen.dart';
import '../rewards/rewards_admin_screen.dart';
import '../sponsored_ads/presentation/sponsored_ads_admin_screen.dart';
import 'commerce_hub_strings.dart';

class CommerceHubScreen extends StatefulWidget {
  const CommerceHubScreen({
    super.key,
    required this.repository,
    required this.capabilities,
    required this.onOpenDestination,
    this.onAuthoritiesRead,
  });
  final AdminRepository repository;
  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpenDestination;

  /// Told when the points store tab read the staff authorities again.
  final ValueChanged<Set<String>>? onAuthoritiesRead;
  @override
  State<CommerceHubScreen> createState() => CommerceHubScreenState();
}

class CommerceHubScreenState extends State<CommerceHubScreen> {
  final partnersKey = GlobalKey<PartnersScreenState>();
  final pointsStoreKey = GlobalKey<PointsStoreScreenState>();
  final generalStoreKey = GlobalKey<StoreAdminScreenState>();
  final groceryKey = GlobalKey<GroceryAdminScreenState>();
  final pointsKey = GlobalKey<PointsControlScreenState>();
  final videoKey = GlobalKey<AdsAdminScreenState>();
  final dailyKey = GlobalKey<DailyRewardsAdminScreenState>();
  final drawsKey = GlobalKey<RewardsAdminScreenState>();
  final tiersKey = GlobalKey<PartnerTiersScreenState>();
  final categoriesKey = GlobalKey<StoreCategoriesScreenState>();
  final sponsoredKey = GlobalKey<SponsoredAdsAdminScreenState>();
  static const _points = 6,
      _sponsoredAds = 7,
      _rewardedVideos = 8,
      _dailyRewards = 9,
      _draws = 10;

  /// Screens with unsaved edits stay alive while another chip is shown, and
  /// are not read again behind them.
  static const _keepsDrafts = [_points, _dailyRewards];

  /// Screens that also stay alive: coming back shows what was there at once,
  /// while a new read runs quietly.
  static const _keepsContent = [0, 1, 4, 5, _sponsoredAds];
  static const _kept = [..._keepsDrafts, ..._keepsContent];
  final _built = <int>{};
  int selected = 0;
  bool focusApplied = false;
  /// The tab stays reachable while the authorities are unknown, to offer the retry.
  bool get _hasPointsStore =>
      widget.capabilities.pointsStoreAuthoritiesUnknown ||
      widget.capabilities.allowsAny(const {
        AdminCapability.pointsStoreManage,
        AdminCapability.pointsStoreHandover,
      });
  Future<void> refresh() async {
    switch (selected) {
      case 0:
        await partnersKey.currentState?.load();
      case 1:
        await pointsStoreKey.currentState?.refresh();
      case 4:
        await tiersKey.currentState?.refresh();
      case 5:
        await categoriesKey.currentState?.refresh();
      case _sponsoredAds:
        await sponsoredKey.currentState?.refresh();
      case 3:
        await generalStoreKey.currentState?.load();
      case 2:
        await groceryKey.currentState?.load();
      case _points:
        await pointsKey.currentState?.refresh();
      case _rewardedVideos:
        await videoKey.currentState?.refresh();
      case _dailyRewards:
        await dailyKey.currentState?.refresh();
      case _draws:
        await drawsKey.currentState?.refresh();
    }
  }

  void _select(int section) {
    if (section == selected) return;
    final again = _keepsContent.contains(section) && _built.contains(section);
    setState(() => selected = section);
    if (again) unawaited(refresh());
  }

  @override
  Widget build(BuildContext context) {
    if (!focusApplied) {
      final focus = AdminFocusScope.of(context);
      selected = focus == AdminFocus.grocery
          ? 2
          : focus == AdminFocus.pointsStore
          ? 1
          : focus == AdminFocus.commerce
          ? 3
          : 0;
      focusApplied = true;
    }
    final focus = AdminFocusScope.of(context);
    final sections = <int, String>{
      if (AdminFeatureVisibility.grocery &&
          focus == AdminFocus.grocery &&
          widget.capabilities.allows(AdminCapability.groceryManagement))
        2: 'دكان الحارة',
      if (focus == AdminFocus.pointsStore && _hasPointsStore)
        1: PointsStoreStrings.tab,
      if (AdminFeatureVisibility.generalStore &&
          focus == AdminFocus.commerce &&
          widget.capabilities.allows(AdminCapability.storeCatalog))
        3: 'المتجر العام',
      if (widget.capabilities.allows(AdminCapability.partners)) 0: 'الشركاء',
      if (widget.capabilities.allows(AdminCapability.partners))
        4: 'رتب الشركاء',
      if (widget.capabilities.allows(AdminCapability.partners))
        5: StoreCategoriesStrings.tab,
      if (AdminFeatureVisibility.generalStore &&
          widget.capabilities.allows(AdminCapability.storeCatalog))
        3: 'المتجر العام',
      if (_hasPointsStore) 1: PointsStoreStrings.tab,
      if (AdminFeatureVisibility.grocery &&
          widget.capabilities.allows(AdminCapability.groceryManagement))
        2: 'دكان الحارة',
      if (AdminFeatureVisibility.pointsSettings &&
          widget.capabilities.allows(AdminCapability.points))
        _points: CommerceHubStrings.points,
      if (widget.capabilities.allows(AdminCapability.ads))
        _sponsoredAds: CommerceHubStrings.sponsoredAds,
      if (AdminFeatureVisibility.rewardedVideos &&
          widget.capabilities.allows(AdminCapability.ads))
        _rewardedVideos: CommerceHubStrings.rewardedVideos,
      if (AdminFeatureVisibility.dailyRewards &&
          widget.capabilities.allows(AdminCapability.dailyRewards))
        _dailyRewards: CommerceHubStrings.dailyRewards,
      if (AdminFeatureVisibility.draws &&
          widget.capabilities.allows(AdminCapability.rewards))
        _draws: CommerceHubStrings.draws,
    };
    if (sections.isEmpty) {
      return const Center(child: Text('لا توجد أدوات متجر متاحة لهذا الحساب.'));
    }
    if (!sections.containsKey(selected)) selected = sections.keys.first;
    if (_kept.contains(selected)) _built.add(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Text(
            CommerceHubStrings.title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AdminPalette.forest,
            ),
          ),
        ),
        AdminSectionChips<int>(
          sections: sections,
          selected: selected,
          onSelected: _select,
          highlighted: (section) => focus?.highlightsCommerce(section) ?? false,
        ),
        Expanded(
          child: IndexedStack(
            index: _kept.indexOf(selected) + 1,
            sizing: StackFit.expand,
            children: [
              _kept.contains(selected)
                  ? const SizedBox.shrink()
                  : _section(selected),
              for (final id in _kept)
                _built.contains(id)
                    ? TickerMode(enabled: id == selected, child: _section(id))
                    : const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _section(int id) => switch (id) {
    0 => PartnersScreen(
      key: partnersKey,
      repository: widget.repository,
      canReviewProducts: widget.capabilities.allows(AdminCapability.storeCatalog),
    ),
    4 => PartnerTiersScreen(key: tiersKey),
    5 => StoreCategoriesScreen(key: categoriesKey),
    1 => PointsStoreScreen(
      key: pointsStoreKey,
      canManage: widget.capabilities.allows(AdminCapability.pointsStoreManage),
      canHandover: widget.capabilities.allows(
        AdminCapability.pointsStoreHandover,
      ),
      authoritiesUnknown: widget.capabilities.pointsStoreAuthoritiesUnknown,
      onAuthoritiesRead: widget.onAuthoritiesRead,
    ),
    3 => StoreAdminScreen(
      key: generalStoreKey,
      section: 'general',
      repository: widget.repository,
      role: widget.capabilities.role,
    ),
    _sponsoredAds => SponsoredAdsAdminScreen(key: sponsoredKey),
    _points => AdminRewardsFocus(
      child: PointsControlScreen(
        key: pointsKey,
        repository: widget.repository,
      ),
    ),
    _rewardedVideos => AdminRewardsFocus(
      child: AdsAdminScreen(
        key: videoKey,
        repository: widget.repository,
        role: widget.capabilities.role,
        embedded: true,
        rewardedOnly: true,
      ),
    ),
    _dailyRewards => AdminRewardsFocus(
      child: DailyRewardsAdminScreen(
        key: dailyKey,
        repository: widget.repository,
        embedded: true,
      ),
    ),
    _draws => AdminRewardsFocus(
      child: RewardsAdminScreen(
        key: drawsKey,
        repository: widget.repository,
        embedded: true,
      ),
    ),
    _ => GroceryAdminScreen(
      key: groceryKey,
      repository: widget.repository,
      managementOnly: true,
      initialTabIndex: 1,
    ),
  };
}
