import '../partners/partner_gifts_screen.dart';
import '../../core/focus/admin_focus.dart';
import 'package:flutter/material.dart';
import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../ads/ads_admin_screen.dart';
import '../points/points_control_screen.dart';
import '../daily_rewards/daily_rewards_admin_screen.dart';
import 'rewards_admin_screen.dart';

class RewardsHubScreen extends StatefulWidget {
  const RewardsHubScreen({
    super.key,
    required this.repository,
    required this.capabilities,
    required this.onOpenDestination,
  });
  final AdminRepository repository;
  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpenDestination;
  @override
  State<RewardsHubScreen> createState() => RewardsHubScreenState();
}

class RewardsHubScreenState extends State<RewardsHubScreen> {
  final videoKey = GlobalKey<AdsAdminScreenState>();
  final pointsKey = GlobalKey<PointsControlScreenState>();
  final dailyKey = GlobalKey<DailyRewardsAdminScreenState>();
  final drawsKey = GlobalKey<RewardsAdminScreenState>();
  int selected = 1;
  final built = <int>{};
  Future<void> refresh() async {
    switch (selected) {
      case 0:
        await videoKey.currentState?.refresh();
      case 1:
        await pointsKey.currentState?.refresh();
      case 2:
        await dailyKey.currentState?.refresh();
      case 3:
        await drawsKey.currentState?.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final focused = AdminFocusScope.of(context) == AdminFocus.pointsStore;
    final sections = <int, String>{
      if (widget.capabilities.allows(AdminCapability.points)) 1: 'النقاط',
      if (widget.capabilities.allows(AdminCapability.ads)) 0: 'شاهد واربح',
      if (widget.capabilities.allows(AdminCapability.dailyRewards))
        2: 'امسح واربح',
      if (widget.capabilities.allows(AdminCapability.rewards)) 3: 'السحوبات',
    };
    final extras = <AdminDestinationId, String>{
      if (widget.capabilities.allows(AdminCapability.ads))
        AdminDestinationId.ads: 'الحملات الإعلانية',
      if (widget.capabilities.allows(AdminCapability.notifications))
        AdminDestinationId.notifications: 'الإشعارات',
    };
    if (sections.isNotEmpty && !sections.containsKey(selected)) {
      selected = sections.keys.first;
    }
    if (sections.isNotEmpty) built.add(selected);
    return AdminRewardsFocus(child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'المكافآت',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AdminPalette.forest,
                  ),
                ),
              ),
              if (extras.isNotEmpty)
                PopupMenuButton<AdminDestinationId>(
                  tooltip: 'أدوات إضافية',
                  onSelected: (id) =>
                      widget.onOpenDestination(AdminRouteIntent(id)),
                  itemBuilder: (_) => extras.entries
                      .map(
                        (e) =>
                            PopupMenuItem(value: e.key, child: Text(e.value)),
                      )
                      .toList(),
                ),
            ],
          ),
        ),
        if (sections.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal:16), child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerGiftsScreen(repository:widget.repository))), icon: const Icon(Icons.card_giftcard), label: const Text('هدايا الشركاء الشهرية'))),
        if (sections.isEmpty)
          const Expanded(
            child: Center(
              child: Text('لا توجد أدوات مكافآت متاحة لهذا الحساب.'),
            ),
          )
        else ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final e in sections.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: AdminFocusGlow(
                      enabled: focused,
                      child: ChoiceChip(
                      label: Text(e.value),
                      selected: selected == e.key,
                      showCheckmark: false,
                      selectedColor: AdminPalette.forest,
                      backgroundColor: focused ? AdminPalette.gold.withValues(alpha: .08) : null,
                      side: focused ? BorderSide(color: AdminPalette.gold.withValues(alpha: .55)) : null,
                      labelStyle: TextStyle(
                        color: selected == e.key
                            ? AdminPalette.surface
                            : AdminPalette.forest,
                      ),
                      onSelected: (_) => setState(() => selected = e.key),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: sections.keys.toList().indexOf(selected),
              children: [
                for (final id in sections.keys)
                  !built.contains(id)
                      ? const SizedBox.shrink()
                      : switch (id) {
                          0 => AdsAdminScreen(
                            key: videoKey,
                            repository: widget.repository,
                            role: widget.capabilities.role,
                            embedded: true,
                            rewardedOnly: true,
                          ),
                          1 => PointsControlScreen(
                            key: pointsKey,
                            repository: widget.repository,
                          ),
                          2 => DailyRewardsAdminScreen(
                            key: dailyKey,
                            repository: widget.repository,
                            embedded: true,
                          ),
                          _ => RewardsAdminScreen(
                            key: drawsKey,
                            repository: widget.repository,
                            embedded: true,
                          ),
                        },
              ],
            ),
          ),
        ],
      ],
    ));
  }
}
