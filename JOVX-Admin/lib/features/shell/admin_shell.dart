import 'dart:async';

import 'package:flutter/material.dart';

import '../admin_notifications/presentation/admin_notification_bell.dart';
import '../app_update/presentation/app_update_screen.dart';
import '../../core/focus/admin_focus.dart';
import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/state/admin_overview_controller.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../commerce/commerce_hub_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../members/members_screen.dart';
import '../records/records_hub_screen.dart';
import '../notifications/admin_push_service.dart';
import '../notifications/refresh_after_push.dart';
import '../points_store/presentation/points_store_screen.dart';
import '../points_store/presentation/points_store_strings.dart';
import 'admin_account_screen.dart';
import 'admin_bottom_bar.dart';
import 'admin_contact_numbers_screen.dart';
import 'admin_destination_page_factory.dart';
import 'admin_quick_action_flows.dart';
import 'admin_quick_actions.dart';
import 'admin_shell_app_bar.dart';
import 'admin_shell_strings.dart';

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

class _AdminShellState extends State<AdminShell> with RefreshAfterPush {
  /// Rebuilt when the session authorities are read again (points store retry).
  late AdminCapabilities capabilities;
  late final AdminOverviewController overview;
  AdminRootSection selectedRoot = AdminRootSection.dashboard;
  final Set<AdminRootSection> builtRoots = {AdminRootSection.dashboard};
  final homeKey = GlobalKey<DashboardScreenState>();
  final membersKey = GlobalKey<MembersScreenState>();
  final commerceKey = GlobalKey<CommerceHubScreenState>();
  final pointsStoreKey = GlobalKey<PointsStoreScreenState>();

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
    if (!AdminDestinationRegistry.canOpen(
      intent.destination,
      capabilities,
      payload: intent.payload,
    )) {
      showAdminSnack(context, 'هذه الوجهة غير متاحة ضمن صلاحيات الحساب.', error: true);
      return;
    }

    final root = AdminDestinationRegistry.rootOf(intent.destination);
    // The records have no tab: they open from the account page, over
    // whichever tab is showing.
    if (intent.destination == AdminDestinationId.moreHub) {
      await _push(_records());
      return;
    }
    // Only a tab changes the tab: a page opens over the one showing, so back returns there.
    final isTab = AdminDestinationRegistry.isRoot(intent.destination);
    if (isTab &&
        root != AdminRootSection.more &&
        (selectedRoot != root || !builtRoots.contains(root))) {
      setState(() {
        selectedRoot = root;
        builtRoots.add(root);
      });
    }

    if (isTab) return;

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
      label: AdminShellStrings.home,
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
    if (capabilities.allows(AdminCapability.membersRead))
      _AdminTab(
        root: AdminRootSection.members,
        label: AdminShellStrings.members,
        icon: Icons.people_outline_rounded,
        selectedIcon: Icons.people_rounded,
        builder: () => MembersScreen(
          key: membersKey,
          canWrite: capabilities.allows(AdminCapability.membersWrite),
          canReview: capabilities.allows(AdminCapability.membershipReview),
          canDelete: capabilities.allows(AdminCapability.accountDeletions),
        ),
      ),
    if (capabilities.hasCommerceTools)
      _AdminTab(
        root: AdminRootSection.commerce,
        label: AdminShellStrings.commerce,
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront_rounded,
        builder: () => CommerceHubScreen(
          key: commerceKey,
          onCampaigns: (shown) => setState(() => campaignsShown = shown),
          repository: widget.repository,
          capabilities: capabilities,
          onOpenDestination: _openDestination,
        ),
      ),
    if (capabilities.hasPointsStore)
      _AdminTab(
        root: AdminRootSection.pointsStore,
        label: PointsStoreStrings.tab,
        icon: Icons.redeem_outlined,
        selectedIcon: Icons.redeem,
        builder: () => PointsStoreScreen(
          key: pointsStoreKey,
          canManage: capabilities.allows(AdminCapability.pointsStoreManage),
          canHandover: capabilities.allows(
            AdminCapability.pointsStoreHandover,
          ),
          authoritiesUnknown: capabilities.pointsStoreAuthoritiesUnknown,
          onAuthoritiesRead: _authoritiesRead,
        ),
      ),
  ];

  @override
  void refreshAfterPush() => unawaited(
    selectedRoot == AdminRootSection.commerce
        ? commerceKey.currentState?.refreshLists() ?? Future<void>.value()
        : _reload(),
  );

  /// Reads the open tab again: after something was created from «+», an alert or a return to the app.
  Future<void> _reload() async {
    switch (selectedRoot) {
      case AdminRootSection.dashboard:
        await homeKey.currentState?.refresh();
      case AdminRootSection.members:
        await membersKey.currentState?.load();
      case AdminRootSection.commerce:
        await commerceKey.currentState?.refresh();
      case AdminRootSection.pointsStore:
        await pointsStoreKey.currentState?.refresh();
      case AdminRootSection.operations:
      case AdminRootSection.more:
        break;
    }
  }

  Future<void> _create(Future<bool> Function(BuildContext) flow) async {
    if (await flow(context) && mounted) await _reload();
  }

  /// A tab picked on the bar. The points store shows what it had at once and
  /// reads again quietly: reservations change while another tab is open.
  void _select(AdminRootSection root) {
    final again =
        root == AdminRootSection.pointsStore &&
        root != selectedRoot &&
        builtRoots.contains(root);
    setState(() {
      selectedRoot = root;
      builtRoots.add(root);
    });
    if (again) unawaited(_reload());
  }

  /// Shows a tab and waits until it is on screen.
  Future<void> _show(AdminRootSection root) async {
    setState(() {
      selectedRoot = root;
      builtRoots.add(root);
    });
    await WidgetsBinding.instance.endOfFrame;
  }

  /// The commerce tab's section: false for the partners, true for campaigns.
  bool? campaignsShown;

  /// What a tap on «+» creates on the open tab, and what it is called there;
  /// an account that cannot do it gets the sale.
  ({String id, String? label}) _tapFor(List<AdminQuickAction> actions) {
    final onCampaigns =
        campaignsShown ?? !capabilities.allows(AdminCapability.partners);
    final (String id, String? label) = switch (selectedRoot) {
      AdminRootSection.members => ('sale', AdminShellStrings.addMember),
      AdminRootSection.commerce when onCampaigns => (
        'campaign',
        AdminShellStrings.newCampaign,
      ),
      AdminRootSection.commerce => ('partner', null),
      AdminRootSection.pointsStore => (
        'product',
        AdminShellStrings.newProduct,
      ),
      _ => ('sale', null),
    };
    return actions.any((action) => action.id == id)
        ? (id: id, label: label)
        : (id: 'sale', label: null);
  }

  /// What «+» can create for this account; the server still decides.
  List<AdminQuickAction> get quickActions => [
    if (capabilities.allows(AdminCapability.membersWrite))
      AdminQuickAction(
        id: 'sale',
        label: AdminShellStrings.quickSale,
        icon: Icons.card_membership_outlined,
        run: () => _create(AdminQuickActionFlows.sale),
      ),
    if (capabilities.allows(AdminCapability.partners)) ...[
      AdminQuickAction(
        id: 'partner',
        label: AdminShellStrings.quickPartner,
        icon: Icons.add_business_outlined,
        run: () async {
          await _show(AdminRootSection.commerce);
          await commerceKey.currentState?.addPartner();
        },
      ),
      AdminQuickAction(
        id: 'topup',
        label: AdminShellStrings.quickTopup,
        icon: Icons.account_balance_wallet_outlined,
        run: () => _create(AdminQuickActionFlows.topup),
      ),
    ],
    if (capabilities.allows(AdminCapability.notifications))
      AdminQuickAction(
        id: 'message',
        label: AdminShellStrings.quickMessage,
        icon: Icons.campaign_outlined,
        run: () => _create(AdminQuickActionFlows.message),
      ),
    if (capabilities.allows(AdminCapability.ads))
      AdminQuickAction(
        id: 'campaign',
        label: AdminShellStrings.quickCampaign,
        icon: Icons.ads_click_outlined,
        run: () => _create(AdminQuickActionFlows.campaign),
      ),
    if (capabilities.allows(AdminCapability.pointsStoreManage))
      AdminQuickAction(
        id: 'product',
        label: AdminShellStrings.quickProduct,
        icon: Icons.redeem_outlined,
        run: () => _create(AdminQuickActionFlows.product),
      ),
  ];

  /// Whether this account reads records (the server still decides).
  bool get _hasRecords =>
      capabilities.hasOversightTools || !capabilities.hasProgramTools;

  Widget _records() => AdminFocusScope(
    focus: widget.identity.focus,
    child: Scaffold(
      appBar: AppBar(title: const Text(AdminShellStrings.records)),
      body: RecordsHubScreen(
        repository: widget.repository,
        capabilities: capabilities,
        onOpenDestination: _openDestination,
      ),
    ),
  );

  Future<void> _account() => _push(
    AdminAccountScreen(
      identity: widget.identity,
      // The server enforces SUPER_ADMIN; this only hides the entries.
      showContactSettings: capabilities.role == 'super_admin',
      showRecords: _hasRecords,
      onAction: (action) => unawaited(_accountAction(action)),
    ),
  );

  Future<void> _accountAction(AdminAccountAction action) async {
    switch (action) {
      case AdminAccountAction.records:
        await _push(_records());
      case AdminAccountAction.contactNumbers:
        await _push(const AdminContactNumbersScreen());
      case AdminAccountAction.appUpdate:
        await _push(const AppUpdateScreen());
      case AdminAccountAction.logout:
        await _confirmLogout();
    }
  }

  Future<void> _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تسجيل الخروج؟'),
        content: const Text(AdminAccountStrings.logoutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            style: adminDangerButton,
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
    final actions = quickActions;
    final tap = _tapFor(actions);

    return AdminFocusScope(
      focus: widget.identity.focus,
      child: Scaffold(
        appBar: AdminShellAppBar(
          onAccount: _account,
          bell: AdminNotificationBell(
            canSend: capabilities.allows(AdminCapability.notifications),
            canSwitchKinds: capabilities.role == 'super_admin',
            onOpenNotice: (notice) => unawaited(
              _openDestination(
                AdminRouteIntent.fromPayload(notice.tapPayload),
              ),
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
        bottomNavigationBar: AdminBottomBar(
          selectedIndex: currentIndex,
          onSelected: (value) => _select(items[value].root),
          actions: actions,
          tapId: tap.id,
          tapLabel: tap.label,
          tabs: [
            for (final item in items)
              AdminBarTab(
                label: item.label,
                icon: item.icon,
                selectedIcon: item.selectedIcon,
                highlighted:
                    widget.identity.focus?.highlightsRoot(item.root) ?? false,
              ),
          ],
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
