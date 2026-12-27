import 'package:flutter/material.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/theme/admin_tokens.dart';
import '../membership_sale/presentation/membership_sale_screen.dart';
import '../partner_wallets/domain/partner_wallets.dart';
import '../partner_wallets/presentation/wallet_requests_screen.dart';
import '../points_report/presentation/points_report_screen.dart';
import 'home_task_strings.dart';

/// «اختصارات»: the daily actions of the administration, one tap from Home.
/// An account sees only what its capabilities allow.
class HomeShortcuts extends StatelessWidget {
  const HomeShortcuts({
    super.key,
    required this.capabilities,
    required this.onOpen,
  });

  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpen;

  Future<void> _push(BuildContext context, Widget page) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final shortcuts = [
      if (capabilities.allows(AdminCapability.membersWrite))
        _Shortcut(
          id: 'sale',
          icon: Icons.add_card_outlined,
          label: HomeTaskStrings.shortcutSale,
          onTap: () => _push(context, const MembershipSaleScreen()),
        ),
      if (capabilities.allows(AdminCapability.notifications))
        _Shortcut(
          id: 'notification',
          icon: Icons.campaign_outlined,
          label: HomeTaskStrings.shortcutNotification,
          onTap: () => onOpen(
            const AdminRouteIntent(AdminDestinationId.notifications),
          ),
        ),
      if (capabilities.allows(AdminCapability.ads))
        _Shortcut(
          id: 'ads',
          icon: Icons.ads_click_outlined,
          label: HomeTaskStrings.shortcutAds,
          onTap: () => onOpen(const AdminRouteIntent(AdminDestinationId.ads)),
        ),
      if (capabilities.allows(AdminCapability.partners))
        _Shortcut(
          id: 'topups',
          icon: Icons.account_balance_wallet_outlined,
          label: HomeTaskStrings.shortcutTopups,
          onTap: () => _push(
            context,
            const WalletRequestsScreen(kind: WalletRequestKind.topup),
          ),
        ),
      if (capabilities.allows(AdminCapability.partners))
        _Shortcut(
          id: 'points',
          icon: Icons.stacked_bar_chart_outlined,
          label: HomeTaskStrings.shortcutPoints,
          onTap: () => _push(context, const PointsReportScreen()),
        ),
    ];
    if (shortcuts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AdminSpace.md,
        AdminSpace.sm,
        AdminSpace.md,
        AdminSpace.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            HomeTaskStrings.shortcutsTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AdminSpace.xs),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AdminPalette.surface,
              borderRadius: BorderRadius.circular(AdminRadius.medium),
              border: Border.all(color: AdminPalette.line),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AdminSpace.xxs,
                vertical: AdminSpace.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final shortcut in shortcuts) Expanded(child: shortcut),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.id,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String id;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: ValueKey('home-shortcut-$id'),
    onTap: onTap,
    borderRadius: BorderRadius.circular(AdminRadius.small),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AdminSpace.xxs,
        vertical: AdminSpace.xxs,
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AdminPalette.greenSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AdminPalette.forest, size: 26),
          ),
          const SizedBox(height: AdminSpace.xs),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.3,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}
