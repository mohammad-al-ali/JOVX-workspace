import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/theme/admin_tokens.dart';
import '../../widgets/admin_tile_grid.dart';
import '../partner_logo_review/partner_logo_review_providers.dart';
import '../partner_logo_review/presentation/logo_review_screen.dart';
import '../partner_wallets/partner_wallets_providers.dart';
import '../product_review/product_review_providers.dart';
import '../renewal_requests/presentation/renewal_request_providers.dart';
import '../support/support_providers.dart';
import 'home_needs_controller.dart';
import 'home_task_strings.dart';

/// «يحتاج قرارك»: how much work waits, each tile opening its screen.
class HomeNeeds extends StatefulWidget {
  const HomeNeeds({
    super.key,
    required this.capabilities,
    required this.onOpen,
  });

  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpen;

  @override
  State<HomeNeeds> createState() => HomeNeedsState();
}

class HomeNeedsState extends State<HomeNeeds> {
  late final HomeNeedsController controller;

  ProviderContainer get _scope =>
      ProviderScope.containerOf(context, listen: false);

  @override
  void initState() {
    super.initState();
    controller = HomeNeedsController(
      capabilities: widget.capabilities,
      products: () => _scope.read(productReviewRepositoryProvider),
      logos: () => _scope.read(logoReviewRepositoryProvider),
      renewals: () => _scope.read(renewalRequestRepositoryProvider),
      wallets: () => _scope.read(partnerWalletRepositoryProvider),
      support: () => _scope.read(adminSupportRepositoryProvider),
    );
    controller.refresh();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> refresh({bool force = true}) => controller.refresh(force: force);

  Future<void> _open(HomeNeed need) async {
    switch (need) {
      case HomeNeed.products:
        await widget.onOpen(
          const AdminRouteIntent(AdminDestinationId.storeReview),
        );
      case HomeNeed.renewals:
        await widget.onOpen(
          const AdminRouteIntent(AdminDestinationId.membershipRenewals),
        );
      case HomeNeed.support:
        await widget.onOpen(
          const AdminRouteIntent(AdminDestinationId.supportWaiting),
        );
      case HomeNeed.walletTopups:
        await widget.onOpen(
          const AdminRouteIntent(AdminDestinationId.walletTopups),
        );
      case HomeNeed.walletRefunds:
        await widget.onOpen(
          const AdminRouteIntent(AdminDestinationId.walletRefunds),
        );
      case HomeNeed.logos:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const LogoReviewScreen()),
        );
    }
    if (mounted) await controller.refresh();
  }

  static IconData _icon(HomeNeed need) => switch (need) {
    HomeNeed.products => Icons.rate_review_outlined,
    HomeNeed.logos => Icons.image_search_outlined,
    HomeNeed.renewals => Icons.autorenew,
    HomeNeed.walletTopups => Icons.account_balance_wallet_outlined,
    HomeNeed.walletRefunds => Icons.assignment_return_outlined,
    HomeNeed.support => Icons.support_agent,
  };

  String _status(HomeNeed need) {
    final value = controller.counts[need];
    if (value == null) {
      return controller.failed.contains(need)
          ? HomeTaskStrings.countFailed
          : HomeTaskStrings.counting;
    }
    return HomeTaskStrings.waiting(value.count, more: value.more);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (controller.needs.isEmpty) return const SizedBox.shrink();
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
              HomeTaskStrings.needsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AdminSpace.xs),
            AdminTileGrid(
              tiles: [
                for (final need in controller.needs)
                  AdminTile(
                    key: ValueKey('home-need-${need.name}'),
                    icon: _icon(need),
                    label: HomeTaskStrings.need(need),
                    detail: _status(need),
                    marked: (controller.counts[need]?.count ?? 0) > 0,
                    onTap: () => _open(need),
                  ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
