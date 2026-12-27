import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/partner_wallets.dart';
import 'partner_wallet_strings.dart';

/// The four payment methods the server knows, one to choose.
class WalletMethodChips extends StatelessWidget {
  const WalletMethodChips({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
    this.error,
  });

  final String label;
  final WalletPaymentMethod? selected;
  final ValueChanged<WalletPaymentMethod> onSelected;
  final bool enabled;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: small),
        const SizedBox(height: AdminSpace.xxs),
        Wrap(
          spacing: AdminSpace.xs,
          runSpacing: AdminSpace.xxs,
          children: [
            for (final method in WalletPaymentMethod.values)
              ChoiceChip(
                key: Key('wallet-method-${method.name}'),
                label: Text(PartnerWalletStrings.method(method)),
                selected: selected == method,
                onSelected: enabled ? (_) => onSelected(method) : null,
              ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: AdminSpace.xxs),
            child: Text(
              error!,
              style: small?.copyWith(color: AdminPalette.danger),
            ),
          ),
      ],
    );
  }
}
