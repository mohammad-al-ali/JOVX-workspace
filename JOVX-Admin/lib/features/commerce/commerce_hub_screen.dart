import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/focus/admin_focus.dart';
import '../../core/access/admin_capabilities.dart';
import '../../core/access/admin_feature_visibility.dart';
import '../../core/navigation/admin_destination.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_section_chips.dart';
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
    this.onCampaigns,
  });
  final AdminRepository repository;
  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpenDestination;

  /// Told when a chip changes the section: true for the ad campaigns.
  final ValueChanged<bool>? onCampaigns;

  @override
  State<CommerceHubScreen> createState() => CommerceHubScreenState();
}

class CommerceHubScreenState extends State<CommerceHubScreen> {
  final partnersKey = GlobalKey<PartnersScreenState>();
  final generalStoreKey = GlobalKey<StoreAdminScreenState>();
  final groceryKey = GlobalKey<GroceryAdminScreenState>();
  final pointsKey = GlobalKey<PointsControlScreenState>();
  final videoKey = GlobalKey<AdsAdminScreenState>();
  final dailyKey = GlobalKey<DailyRewardsAdminScreenState>();
  final drawsKey = GlobalKey<RewardsAdminScreenState>();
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
  static const _keepsContent = [0, _sponsoredAds];
  static const _kept = [..._keepsDrafts, ..._keepsContent];
  final _built = <int>{};
  int selected = 0;
  bool focusApplied = false;
  Future<void> refresh() async {
    switch (selected) {
      case 0:
        await partnersKey.currentState?.load();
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

  /// An alert arrived: the lists are read again, a section with unsaved edits is left as it is.
  Future<void> refreshLists() async {
    if (!_keepsDrafts.contains(selected)) await refresh();
  }

  /// Shows the partners and opens the add form (the shell's «+» menu).
  Future<void> addPartner() async {
    // The first build picks the section the account starts on; it comes first.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    _select(0);
    await WidgetsBinding.instance.endOfFrame;
    await partnersKey.currentState?.create();
  }

  void _select(int section) {
    if (section == selected) return;
    final again = _keepsContent.contains(section) && _built.contains(section);
    setState(() => selected = section);
    widget.onCampaigns?.call(section == _sponsoredAds);
    if (again) unawaited(refresh());
  }

  @override
  Widget build(BuildContext context) {
    if (!focusApplied) {
      final focus = AdminFocusScope.of(context);
      selected = focus == AdminFocus.grocery
          ? 2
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
      if (AdminFeatureVisibility.generalStore &&
          focus == AdminFocus.commerce &&
          widget.capabilities.allows(AdminCapability.storeCatalog))
        3: 'المتجر العام',
      if (widget.capabilities.allows(AdminCapability.partners)) 0: 'الشركاء',
      if (AdminFeatureVisibility.generalStore &&
          widget.capabilities.allows(AdminCapability.storeCatalog))
        3: 'المتجر العام',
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
        const SizedBox(height: 8),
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
