import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/brand/admin_brand_mark.dart';
import '../admin_notifications/presentation/admin_notification_bell.dart';
import '../../core/focus/admin_focus.dart';
import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/state/admin_overview_controller.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../commerce/commerce_hub_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../members/member_management_hub.dart';
import '../records/records_hub_screen.dart';
import '../rewards/rewards_hub_screen.dart';
import '../notifications/admin_push_service.dart';
import 'admin_destination_page_factory.dart';

class AdminShell extends StatefulWidget {
  final AdminRepository repository;
  final AdminIdentity identity;
  final Map<String, dynamic> initialOverview;
  final VoidCallback onLogout;

  const AdminShell({
    super.key,
    required this.repository,
    required this.identity,
    required this.initialOverview,
    required this.onLogout,
  });

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  /// Rebuilt when the session authorities are read again (points store retry).
  late AdminCapabilities capabilities;
  late final AdminOverviewController overview;
  AdminRootSection selectedRoot = AdminRootSection.dashboard;
  final Set<AdminRootSection> builtRoots = {AdminRootSection.dashboard};
  final homeKey = GlobalKey<DashboardScreenState>();
  final membershipKey = GlobalKey<MemberManagementHubState>();
  final commerceKey = GlobalKey<CommerceHubScreenState>();
  final rewardsKey = GlobalKey<RewardsHubScreenState>();
  final recordsKey = GlobalKey<RecordsHubScreenState>();
  bool syncing = false;

  @override
  void initState() {
    super.initState();
    capabilities = AdminCapabilities.forRole(
      widget.identity.role,
      authorities: widget.identity.authorities,
    );
    overview = AdminOverviewController(
      repository: widget.repository,
      initial: widget.initialOverview,
    );
    AdminPushService.instance.navigationRevision.addListener(_onPushNavigation);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPushNavigation());
  }

  @override
  void dispose() {
    AdminPushService.instance.navigationRevision.removeListener(
      _onPushNavigation,
    );
    overview.dispose();
    super.dispose();
  }

  /// The points store tab read the authorities again: the shell's
  /// capabilities follow, so the sections appear without a restart.
  void _authoritiesRead(Set<String> authorities) {
    if (!mounted) return;
    setState(() {
      capabilities = AdminCapabilities.forRole(
        widget.identity.role,
        authorities: authorities,
      );
    });
  }

  Future<void> _openDestination(AdminRouteIntent intent) async {
    if (!mounted) return;
    if (!AdminDestinationRegistry.canOpen(intent.destination, capabilities)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هذه الوجهة غير متاحة ضمن صلاحيات الحساب.'),
        ),
      );
      return;
    }

    final root = AdminDestinationRegistry.rootOf(intent.destination);
    if (selectedRoot != root || !builtRoots.contains(root)) {
      setState(() {
        selectedRoot = root;
        builtRoots.add(root);
      });
    }

    if (AdminDestinationRegistry.isRoot(intent.destination)) return;

    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final page = AdminDestinationPageFactory.build(
      intent: intent,
      repository: widget.repository,
      role: widget.identity.role,
      capabilities: capabilities,
      openDestination: _openDestination,
    );
    if (page == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            AdminFocusScope(focus: widget.identity.focus, child: page),
      ),
    );
  }

  void _onPushNavigation() {
    final payload = AdminPushService.instance.takePendingTapPayload();
    if (payload == null || !mounted) return;
    unawaited(_openDestination(AdminRouteIntent.fromPayload(payload)));
  }

  List<_AdminTab> get tabs => [
    _AdminTab(
      root: AdminRootSection.dashboard,
      label: 'الرئيسية',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      builder: () => DashboardScreen(
        key: homeKey,
        focus: widget.identity.focus,
        onOpenDestination: _openDestination,
        repository: widget.repository,
        capabilities: capabilities,
        active: selectedRoot == AdminRootSection.dashboard,
      ),
    ),
    if (capabilities.hasMemberTools)
      _AdminTab(
        root: AdminRootSection.members,
        label: 'إدارة العضوية',
        icon: Icons.people_outline_rounded,
        selectedIcon: Icons.people_rounded,
        builder: () => MemberManagementHub(
          key: membershipKey,
          overview: overview,
          capabilities: capabilities,
          onOpenDestination: _openDestination,
        ),
      ),
    if (capabilities.hasCommerceTools)
      _AdminTab(
        root: AdminRootSection.commerce,
        label: 'إدارة المتجر',
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront_rounded,
        builder: () => CommerceHubScreen(
          key: commerceKey,
          repository: widget.repository,
          capabilities: capabilities,
          onOpenDestination: _openDestination,
          onAuthoritiesRead: _authoritiesRead,
        ),
      ),
    if (capabilities.hasProgramTools)
      _AdminTab(
        root: AdminRootSection.rewards,
        label: 'المكافآت',
        icon: Icons.redeem_outlined,
        selectedIcon: Icons.redeem,
        builder: () => RewardsHubScreen(
          key: rewardsKey,
          repository: widget.repository,
          capabilities: capabilities,
          onOpenDestination: _openDestination,
        ),
      ),
    if (capabilities.hasOversightTools || !capabilities.hasProgramTools)
      _AdminTab(
        root: AdminRootSection.more,
        label: capabilities.hasOversightTools ? 'السجلات' : 'المزيد',
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long,
        builder: () => RecordsHubScreen(
          key: recordsKey,
          repository: widget.repository,
          capabilities: capabilities,
          onOpenDestination: _openDestination,
        ),
      ),
  ];

  Future<void> _sync() async {
    if (syncing) return;
    setState(() => syncing = true);
    try {
      if (selectedRoot == AdminRootSection.dashboard) {
        await homeKey.currentState?.refresh();
      } else if (selectedRoot == AdminRootSection.members) {
        await membershipKey.currentState?.refresh();
      } else if (selectedRoot == AdminRootSection.commerce) {
        await commerceKey.currentState?.refresh();
      } else if (selectedRoot == AdminRootSection.rewards) {
        await rewardsKey.currentState?.refresh();
      } else if (selectedRoot == AdminRootSection.more) {
        await recordsKey.currentState?.refresh();
      } else {
        await overview.refresh();
      }
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  Future<void> _account() async {
    final logout = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'حسابي',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (widget.identity.username.isNotEmpty)
                Text('مسؤول ${widget.identity.username}'),
              if (widget.identity.focus != null)
                Text('قسم المتابعة: ${widget.identity.focus!.label}'),
              Text('الصلاحية: ${roleArabic(widget.identity.role)}'),
              const SizedBox(height: 8),
              const Text('معرّف الحساب'),
              SelectableText(
                widget.identity.userId,
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.logout),
                label: const Text('تسجيل الخروج'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || logout != true) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final items = tabs;
    var currentIndex = items.indexWhere((item) => item.root == selectedRoot);
    if (currentIndex < 0) {
      selectedRoot = AdminRootSection.dashboard;
      currentIndex = 0;
    }
    builtRoots.add(selectedRoot);

    return AdminFocusScope(
      focus: widget.identity.focus,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 62,
          automaticallyImplyLeading: false,
          titleSpacing: 8,
          title: SizedBox(
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'JOVX',
                        textDirection: TextDirection.ltr,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.2),
                        style: const TextStyle(
                          color: AdminPalette.forest,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
                const Positioned(
                  right: 0,
                  child: AdminBrandMark(size: 32),
                ),
                Positioned(
                  left: 0,
                  child: Row(
                    textDirection: TextDirection.ltr,
                    children: [
                      AdminNotificationBell(
                        canSend: capabilities.allows(
                          AdminCapability.notifications,
                        ),
                        canSwitchKinds: capabilities.role == 'super_admin',
                        onOpenNotice: (notice) => unawaited(
                          _openDestination(
                            AdminRouteIntent.fromPayload(notice.tapPayload),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'حسابي',
                        onPressed: _account,
                        icon: const Icon(Icons.account_circle_outlined),
                      ),
                      IconButton(
                        tooltip: 'مزامنة',
                        onPressed: syncing ? null : _sync,
                        icon: syncing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: IndexedStack(
          index: currentIndex,
          children: items
              .map(
                (item) => builtRoots.contains(item.root)
                    ? KeyedSubtree(
                        key: ValueKey(item.root),
                        child: TickerMode(enabled: item.root == selectedRoot, child: item.builder()),
                      )
                    : const SizedBox.shrink(),
              )
              .toList(),
        ),
        bottomNavigationBar: NavigationBar(
          height: 56 + MediaQuery.textScalerOf(context).scale(12) * 2,
          selectedIndex: currentIndex,
          onDestinationSelected: (value) => setState(() {
            selectedRoot = items[value].root;
            builtRoots.add(selectedRoot);
          }),
          destinations: items
              .map(
                (item) => NavigationDestination(
                  icon: AdminFocusGlow(
                    enabled:
                        widget.identity.focus?.highlightsRoot(item.root) ??
                        false,
                    child: Icon(item.icon),
                  ),
                  selectedIcon: AdminFocusGlow(
                    enabled:
                        widget.identity.focus?.highlightsRoot(item.root) ??
                        false,
                    child: Icon(item.selectedIcon),
                  ),
                  label:
                      items.length >= 5 ||
                          MediaQuery.textScalerOf(context).scale(12) > 14
                      ? item.label.replaceFirst('إدارة ', 'إدارة\n')
                      : item.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _AdminTab {
  final AdminRootSection root;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget Function() builder;

  const _AdminTab({
    required this.root,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.builder,
  });
}
