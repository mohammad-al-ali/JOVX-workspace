import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_filter_sheet.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_search_row.dart';
import '../../../widgets/admin_widgets.dart';
import '../../wallet_settings/presentation/wallet_settings_screen.dart';
import '../../wallet_settings/presentation/wallet_settings_strings.dart';
import '../domain/partner_wallets.dart';
import '../partner_wallets_providers.dart';
import 'partner_wallet_screen.dart';
import 'partner_wallet_strings.dart';
import 'wallet_list_controller.dart';

/// The partners' wallets on `GET /admin/wallets`: the stopped accounts, the
/// low balances, or all of them, searched by name. A row opens that wallet.
class WalletListScreen extends ConsumerStatefulWidget {
  const WalletListScreen({super.key});

  @override
  ConsumerState<WalletListScreen> createState() => _WalletListScreenState();
}

class _WalletListScreenState extends ConsumerState<WalletListScreen> {
  late final WalletListController controller;
  final search = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller = WalletListController(
      ref.read(partnerWalletRepositoryProvider),
    )..load();
  }

  @override
  void dispose() {
    search.dispose();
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

  Future<void> _chooseFilter() async {
    final chosen = await showAdminFilterSheet<WalletListFilter>(
      context,
      title: PartnerWalletStrings.filterTitle,
      options: [
        for (final filter in WalletListFilter.values)
          (
            value: filter,
            label: PartnerWalletStrings.filter(
              filter,
              controller.rowsOf(filter).length,
            ),
            key: Key('wallet-filter-${filter.name}'),
          ),
      ],
      current: controller.filter,
    );
    if (chosen != null && mounted) controller.show(chosen.value);
  }

  void _clearSearch() {
    search.clear();
    controller.setSearch('');
  }

  void _openSettings() => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const WalletSettingsScreen()),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text(PartnerWalletStrings.listTitle)),
      body: _body(controller),
    ),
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
    final filtered = c.filter != WalletListFilter.all;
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
          AdminSearchRow(
            controller: search,
            hintText: PartnerWalletStrings.search,
            clearTooltip: PartnerWalletStrings.clearSearch,
            filterTooltip: PartnerWalletStrings.filterTooltip,
            filterCount: filtered ? 1 : 0,
            onChanged: c.setSearch,
            onClear: _clearSearch,
            onFilter: _chooseFilter,
            onTools: _openSettings,
            toolsKey: const Key('open-wallet-settings'),
            toolsTooltip: WalletSettingsStrings.title,
            toolsIcon: Icons.settings_outlined,
          ),
          if (filtered)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InputChip(
                label: Text(
                  PartnerWalletStrings.filter(
                    c.filter,
                    c.rowsOf(c.filter).length,
                  ),
                ),
                onDeleted: () => c.show(WalletListFilter.all),
              ),
            ),
          if (c.loading) const LinearProgressIndicator(),
          if (failure != null)
            Padding(
              padding: const EdgeInsets.only(top: AdminSpace.xs),
              child: Text(
                PartnerWalletStrings.stale(
                  PartnerWalletStrings.failure(failure),
                ),
                style: const TextStyle(color: AdminPalette.warning),
              ),
            ),
          if (note != null) ...[
            const SizedBox(height: AdminSpace.xs),
            Text(note, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: AdminSpace.sm),
          if (rows.isEmpty)
            EmptyState(
              c.search.trim().isEmpty
                  ? PartnerWalletStrings.listEmpty(c.filter)
                  : PartnerWalletStrings.noMatch,
            ),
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
    final theme = Theme.of(context).textTheme;
    return Card(
      key: Key('wallet-row-${row.partnerId}'),
      margin: const EdgeInsets.only(bottom: AdminSpace.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AdminRadius.medium),
        child: Padding(
          padding: const EdgeInsets.all(AdminSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.partnerName.isEmpty
                          ? PartnerWalletStrings.unnamedPartner
                          : row.partnerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.titleSmall,
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AdminPalette.muted),
                ],
              ),
              Text(
                PartnerWalletStrings.balance(row.balance),
                style: theme.titleLarge?.copyWith(
                  color: AdminPalette.forest,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (row.held > 0)
                Text(
                  PartnerWalletStrings.held(row.held),
                  style: theme.bodySmall,
                ),
              if (row.pendingRequests > 0)
                Text(
                  PartnerWalletStrings.waitingRequests(row.pendingRequests),
                  style: theme.bodySmall?.copyWith(
                    color: AdminPalette.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const SizedBox(height: AdminSpace.xs),
              Wrap(
                spacing: AdminSpace.xs,
                runSpacing: AdminSpace.xxs,
                children: [
                  AdminStatusChip(
                    row.stopped ? 'blocked' : 'active',
                    label: PartnerWalletStrings.partnerStatus(
                      row.partnerStatus,
                    ),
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
        ),
      ),
    );
  }
}
