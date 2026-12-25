import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_utils.dart';
import '../domain/partner_wallets.dart';
import 'partner_wallet_strings.dart';

/// One waiting request with its two decisions.
class WalletRequestCard extends StatelessWidget {
  const WalletRequestCard({
    super.key,
    required this.request,
    required this.onApprove,
    required this.onReject,
    this.onOpenWallet,
    this.showPartner = true,
    this.deciding = false,
  });

  final WalletRequest request;

  /// Null while another command runs.
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  /// Opens the partner's wallet; null where the wallet is already on screen.
  final VoidCallback? onOpenWallet;
  final bool showPartner;

  /// This request's decision is being sent.
  final bool deciding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final method = request.method;
    final partner = request.partnerName.isEmpty
        ? PartnerWalletStrings.unnamedPartner
        : request.partnerName;
    return Card(
      key: Key('wallet-request-${request.id}'),
      child: Padding(
        padding: const EdgeInsets.all(AdminSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (deciding) const LinearProgressIndicator(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    showPartner
                        ? partner
                        : PartnerWalletStrings.requestKind(request.kind),
                    style: theme.titleMedium,
                  ),
                ),
                const SizedBox(width: AdminSpace.xs),
                Text(
                  PartnerWalletStrings.points(request.amount),
                  style: theme.titleMedium?.copyWith(
                    color: AdminPalette.forest,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AdminSpace.xxs),
            Text(
              PartnerWalletStrings.requestedAt(dateTimeText(request.createdAt)),
              style: theme.bodySmall,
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
            const SizedBox(height: AdminSpace.xs),
            Wrap(
              spacing: AdminSpace.xs,
              runSpacing: AdminSpace.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton(
                  key: Key('wallet-approve-${request.id}'),
                  onPressed: onApprove,
                  child: Text(PartnerWalletStrings.approve(request.kind)),
                ),
                OutlinedButton(
                  key: Key('wallet-reject-${request.id}'),
                  onPressed: onReject,
                  child: const Text(PartnerWalletStrings.reject),
                ),
                if (onOpenWallet != null)
                  TextButton.icon(
                    key: Key('wallet-open-${request.id}'),
                    onPressed: onOpenWallet,
                    icon: const Icon(Icons.account_balance_wallet_outlined),
                    label: const Text(PartnerWalletStrings.openWallet),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
