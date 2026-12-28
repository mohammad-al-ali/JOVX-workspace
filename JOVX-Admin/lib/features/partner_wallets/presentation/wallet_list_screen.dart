import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../../wallet_settings/presentation/wallet_settings_screen.dart';
import '../../wallet_settings/presentation/wallet_settings_strings.dart';
import '../domain/partner_wallets.dart';
import '../partner_wallets_providers.dart';
import 'partner_wallet_screen.dart';
import 'partner_wallet_strings.dart';
import 'wallet_list_controller.dart';

/// The partners' wallets on `GET /admin/wallets`: the stopped accounts, the
/// low balances, or all of them. A row opens that partner's wallet.
class WalletListScreen extends ConsumerStatefulWidget {
  const WalletListScreen({super.key});

  @override
  ConsumerState<WalletListScreen> createState() => _WalletListScreenState();
}

class _WalletListScreenState extends ConsumerState<WalletListScreen> {
  late final WalletListController controller;

  @override
  void initState() {
    super.initState();
    controller = WalletListController(
      ref.read(partnerWalletRepositoryProvider),
    )..load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _open(PartnerWalletSummary row) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PartnerWalletScreen(
          partnerId: row.partnerId,
          partnerName: row.partnerName,
        ),
      ),
    );
    if (mounted) await controller.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller;
      return Scaffold(
        appBar: AppBar(
          title: const Text(PartnerWalletStrings.listTitle),
          actions: [
            IconButton(
              key: const Key('open-wallet-settings'),
              tooltip: WalletSettingsStrings.title,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const WalletSettingsScreen()),
              ),
              icon: const Icon(Icons.tune_outlined),
            ),
            IconButton(
              tooltip: PartnerWalletStrings.refresh,
              onPressed: c.loading ? null : c.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _body(c),
      );
    },
  );

  Widget _body(WalletListController c) {
    final failure = c.failure;
    if (!c.loaded) {
      return failure == null
          ? const Center(child: CircularProgressIndicator())
          : AdminLoadProblem(
              message: PartnerWalletStrings.failure(failure),
              onRetry: c.loading ? null : c.load,
            );
    }
    final rows = c.visible;
    final note = switch (c.filter) {
      WalletListFilter.stopped => PartnerWalletStrings.stoppedNote,
      WalletListFilter.low => PartnerWalletStrings.lowNote,
      WalletListFilter.all => null,
    };
    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView(
        padding: const EdgeInsets.all(AdminSpace.md),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (c.loading) const LinearProgressIndicator(),
          if (failure != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AdminSpace.xs),
              child: Text(
                PartnerWalletStrings.stale(
                  PartnerWalletStrings.failure(failure),
                ),
                style: const TextStyle(color: AdminPalette.warning),
              ),
            ),
          AdminFilterStrip(
            children: [
              for (final filter in WalletListFilter.values)
                ChoiceChip(
                  key: Key('wallet-filter-${filter.name}'),
                  label: Text(
                    PartnerWalletStrings.filter(
                      filter,
                      c.rowsOf(filter).length,
                    ),
                  ),
                  selected: c.filter == filter,
                  onSelected: (_) => c.show(filter),
                ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: AdminSpace.xs),
            Text(note, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: AdminSpace.xs),
          if (rows.isEmpty) EmptyState(PartnerWalletStrings.listEmpty(c.filter)),
          for (final row in rows) _WalletRow(row: row, onTap: () => _open(row)),
        ],
      ),
    );
  }
}

class _WalletRow extends StatelessWidget {
  const _WalletRow({required this.row, required this.onTap});

  final PartnerWalletSummary row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Card(
      key: Key('wallet-row-${row.partnerId}'),
      child: ListTile(
        onTap: onTap,
        title: Text(
          row.partnerName.isEmpty
              ? PartnerWalletStrings.unnamedPartner
              : row.partnerName,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(PartnerWalletStrings.balance(row.balance)),
            if (row.held > 0) Text(PartnerWalletStrings.held(row.held)),
            if (row.pendingRequests > 0)
              Text(
                PartnerWalletStrings.waitingRequests(row.pendingRequests),
                style: small?.copyWith(
                  color: AdminPalette.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            const SizedBox(height: AdminSpace.xxs),
            Wrap(
              spacing: AdminSpace.xs,
              runSpacing: AdminSpace.xxs,
              children: [
                AdminStatusChip(
                  row.stopped ? 'blocked' : 'active',
                  label: PartnerWalletStrings.partnerStatus(row.partnerStatus),
                ),
                if (row.low)
                  const AdminStatusChip(
                    'low',
                    label: PartnerWalletStrings.lowChip,
                  ),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
