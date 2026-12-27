import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_wallets.dart';
import '../partner_wallets_providers.dart';
import 'partner_wallet_controller.dart';
import 'partner_wallet_sections.dart';
import 'partner_wallet_strings.dart';
import 'wallet_request_card.dart';
import 'wallet_request_review.dart';
import 'wallet_topup_screen.dart';

enum _Section { ledger, requests }

/// One partner's wallet on `GET /admin/wallets/{partnerId}`: the balance, the
/// held points, the flags, the waiting requests with their decisions, the
/// movements, and the administration's own top-up.
class PartnerWalletScreen extends ConsumerStatefulWidget {
  const PartnerWalletScreen({
    super.key,
    required this.partnerId,
    required this.partnerName,
  });

  final String partnerId;

  /// Shown until the wallet is read, and when the server sends no name.
  final String partnerName;

  @override
  ConsumerState<PartnerWalletScreen> createState() =>
      _PartnerWalletScreenState();
}

class _PartnerWalletScreenState extends ConsumerState<PartnerWalletScreen> {
  late final PartnerWalletController controller;
  _Section section = _Section.ledger;

  @override
  void initState() {
    super.initState();
    controller = PartnerWalletController(
      ref.read(partnerWalletRepositoryProvider),
      widget.partnerId,
    )..load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  String _name(PartnerWallet wallet) => wallet.partnerName.isNotEmpty
      ? wallet.partnerName
      : widget.partnerName.isNotEmpty
      ? widget.partnerName
      : PartnerWalletStrings.unnamedPartner;

  Future<void> _topUp(PartnerWallet wallet) async {
    final stored = await Navigator.push<WalletRequest>(
      context,
      MaterialPageRoute(
        builder: (_) => WalletTopupScreen(
          controller: controller,
          partnerName: _name(wallet),
        ),
      ),
    );
    if (!mounted) return;
    if (stored != null) {
      showAdminSnack(context, PartnerWalletStrings.toppedUp(stored.amount));
    } else {
      // A top-up whose answer never arrived may still have been recorded.
      await controller.load();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller;
      return Scaffold(
        appBar: AppBar(
          title: const Text(PartnerWalletStrings.walletTitle),
          actions: [
            IconButton(
              tooltip: PartnerWalletStrings.refresh,
              onPressed: c.loading || c.busy ? null : c.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _body(c),
      );
    },
  );

  Widget _body(PartnerWalletController c) {
    final wallet = c.wallet;
    final failure = c.failure;
    if (wallet == null) {
      return failure == null
          ? const Center(child: CircularProgressIndicator())
          : AdminLoadProblem(
              message: PartnerWalletStrings.failure(failure),
              onRetry: c.loading ? null : c.load,
            );
    }
    final idle = !c.loading && !c.busy;
    final waiting = c.waiting;
    final theme = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView(
        padding: const EdgeInsets.all(AdminSpace.md),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (c.loading || c.busy) const LinearProgressIndicator(),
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
          WalletBalancePanel(wallet: wallet, partnerName: widget.partnerName),
          // Only hides the button: the server refuses a stopped partner.
          if (!wallet.frozen) ...[
            const SizedBox(height: AdminSpace.sm),
            FilledButton.icon(
              key: const Key('wallet-topup-open'),
              onPressed: idle ? () => _topUp(wallet) : null,
              icon: const Icon(Icons.add_card_outlined),
              label: const Text(PartnerWalletStrings.topUp),
            ),
          ],
          if (waiting.isNotEmpty) ...[
            const SizedBox(height: AdminSpace.md),
            Text(PartnerWalletStrings.waitingTitle, style: theme.titleMedium),
            const SizedBox(height: AdminSpace.xs),
            for (final request in waiting)
              WalletRequestCard(
                request: request,
                showPartner: false,
                deciding: c.decidingId == request.id,
                onApprove: idle
                    ? () => reviewWalletRequest(
                        context,
                        c,
                        request,
                        approve: true,
                      )
                    : null,
                onReject: idle
                    ? () => reviewWalletRequest(
                        context,
                        c,
                        request,
                        approve: false,
                      )
                    : null,
              ),
          ],
          const SizedBox(height: AdminSpace.md),
          Wrap(
            spacing: AdminSpace.xs,
            runSpacing: AdminSpace.xxs,
            children: [
              for (final entry in const {
                _Section.ledger: PartnerWalletStrings.sectionLedger,
                _Section.requests: PartnerWalletStrings.sectionRequests,
              }.entries)
                ChoiceChip(
                  key: Key('wallet-section-${entry.key.name}'),
                  label: Text(entry.value),
                  selected: section == entry.key,
                  onSelected: (_) => setState(() => section = entry.key),
                ),
            ],
          ),
          const SizedBox(height: AdminSpace.xs),
          ...switch (section) {
            _Section.ledger => _ledger(wallet),
            _Section.requests => _history(c.decided),
          },
        ],
      ),
    );
  }

  List<Widget> _ledger(PartnerWallet wallet) => [
    if (wallet.ledger.isEmpty)
      const EmptyState(
        PartnerWalletStrings.ledgerEmpty,
        icon: Icons.receipt_long_outlined,
      ),
    for (final entry in wallet.ledger) ...[
      WalletLedgerTile(entry: entry),
      const Divider(height: 1),
    ],
  ];

  List<Widget> _history(List<WalletRequest> decided) => [
    if (decided.isEmpty)
      const EmptyState(PartnerWalletStrings.requestsHistoryEmpty),
    for (final request in decided) ...[
      WalletDecidedRequestTile(request: request),
      const Divider(height: 1),
    ],
  ];
}
