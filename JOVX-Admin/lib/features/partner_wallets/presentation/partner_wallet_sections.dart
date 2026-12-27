import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_wallets.dart';
import 'partner_wallet_strings.dart';

/// The partner, the spendable balance, the held points and the flags.
class WalletBalancePanel extends StatelessWidget {
  const WalletBalancePanel({
    super.key,
    required this.wallet,
    required this.partnerName,
  });

  final PartnerWallet wallet;

  /// The name the caller knows, used while the server sends none.
  final String partnerName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final name = wallet.partnerName.isNotEmpty
        ? wallet.partnerName
        : partnerName.isNotEmpty
        ? partnerName
        : PartnerWalletStrings.unnamedPartner;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AdminSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(name, style: theme.titleMedium)),
                const SizedBox(width: AdminSpace.xs),
                AdminStatusChip(
                  wallet.frozen ? 'blocked' : 'active',
                  label: PartnerWalletStrings.partnerStatus(
                    wallet.partnerStatus,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AdminSpace.sm),
            Text(PartnerWalletStrings.balanceLabel, style: theme.bodySmall),
            Text(
              PartnerWalletStrings.points(wallet.balance),
              key: const Key('wallet-balance'),
              style: theme.headlineSmall?.copyWith(
                color: AdminPalette.forest,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AdminSpace.xs),
            Text(PartnerWalletStrings.heldLabel, style: theme.bodySmall),
            Text(
              PartnerWalletStrings.points(wallet.held),
              key: const Key('wallet-held'),
              style: theme.titleMedium,
            ),
            if (wallet.frozen)
              const _Flag(
                key: Key('wallet-frozen'),
                icon: Icons.lock_clock_outlined,
                color: AdminPalette.danger,
                background: AdminPalette.dangerSoft,
                text: PartnerWalletStrings.frozenNote,
              ),
            if (wallet.low)
              _Flag(
                key: const Key('wallet-low'),
                icon: Icons.warning_amber_outlined,
                color: AdminPalette.warning,
                background: AdminPalette.goldSoft,
                text: PartnerWalletStrings.lowBanner(
                  wallet.lowBalanceThreshold,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Flag extends StatelessWidget {
  const _Flag({
    super.key,
    required this.icon,
    required this.color,
    required this.background,
    required this.text,
  });

  final IconData icon;
  final Color color, background;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AdminSpace.sm),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AdminRadius.small),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AdminSpace.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: AdminSpace.xs),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    ),
  );
}

/// One movement of the wallet.
class WalletLedgerTile extends StatelessWidget {
  const WalletLedgerTile({super.key, required this.entry});

  final WalletLedgerEntry entry;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(PartnerWalletStrings.ledgerKind(entry.kind)),
    subtitle: Text(
      '${dateTimeText(entry.createdAt)}\n'
      '${PartnerWalletStrings.balanceAfter(entry.balanceAfter)}',
    ),
    isThreeLine: true,
    trailing: Text(
      PartnerWalletStrings.delta(entry.delta),
      textDirection: TextDirection.ltr,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: entry.delta < 0 ? AdminPalette.danger : AdminPalette.success,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

/// A request that was already decided, with what the decision recorded.
class WalletDecidedRequestTile extends StatelessWidget {
  const WalletDecidedRequestTile({super.key, required this.request});

  final WalletRequest request;

  @override
  Widget build(BuildContext context) {
    final method = request.method;
    final payout = request.payoutMethod;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        '${PartnerWalletStrings.requestKind(request.kind)} • '
        '${PartnerWalletStrings.points(request.amount)}',
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            PartnerWalletStrings.requestedAt(dateTimeText(request.createdAt)),
          ),
          if (request.decidedAt != null)
            Text(
              PartnerWalletStrings.decidedAt(dateTimeText(request.decidedAt)),
            ),
          if (method != null)
            Text(
              PartnerWalletStrings.requestMethod(
                request.kind,
                PartnerWalletStrings.method(method),
              ),
            ),
          if (request.reference.isNotEmpty)
            Text(PartnerWalletStrings.reference(request.reference)),
          if (request.note.isNotEmpty)
            Text(PartnerWalletStrings.note(request.note)),
          if (request.decisionReason.isNotEmpty)
            Text(PartnerWalletStrings.decisionReason(request.decisionReason)),
          if (payout != null)
            Text(
              PartnerWalletStrings.payout(PartnerWalletStrings.method(payout)),
            ),
          if (request.payoutReference.isNotEmpty)
            Text(PartnerWalletStrings.payoutReference(request.payoutReference)),
        ],
      ),
      trailing: AdminStatusChip(
        request.status.name,
        label: PartnerWalletStrings.requestStatus(request.status),
      ),
    );
  }
}
