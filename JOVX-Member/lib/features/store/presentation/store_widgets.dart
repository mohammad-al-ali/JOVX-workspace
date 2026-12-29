import 'package:flutter/material.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../../../core/localization/jovx_l10n.dart';

/// Store API fields are whole Syrian pounds (`*_syp`), not the legacy
/// hundredth-pound ledger units used by membership/savings endpoints.
String storeMoney(int value) => jovxL10n.commonAmountSyp(JovxCurrency.formatNumber(value));

String storeStatusLabel(String status) {
  final labels = {
    'pending_payment': jovxL10n.orderStatusPendingPayment,
    'paid': jovxL10n.orderStatusPaid,
    'processing': jovxL10n.orderStatusProcessing,
    'completed': jovxL10n.commonCompleted,
    'cancelled': jovxL10n.orderStatusCancelled,
    'awaiting_payment': jovxL10n.orderStatusPendingPayment,
    'pending': jovxL10n.orderStatusPendingAcceptance,
    'accepted': jovxL10n.orderStatusAccepted,
    'preparing': jovxL10n.orderStatusPreparing,
    'ready': jovxL10n.orderStatusReady,
    'out_for_delivery': jovxL10n.orderStatusProcessing,
    'assigned': jovxL10n.orderStatusInProgress,
    'picked_up': jovxL10n.orderStatusPickedUp,
    'in_transit': jovxL10n.orderStatusInTransit,
    'arrived': jovxL10n.orderStatusArrived,
    'delivered': jovxL10n.orderStatusDelivered,
  };
  return labels[status] ?? status;
}

class StoreBadge extends StatelessWidget {
  final String text;
  final IconData? icon;
  final bool value;

  const StoreBadge(
    this.text, {
    super.key,
    this.icon,
    this.value = false,
  });

  @override
  Widget build(BuildContext context) {
    final background =
        value ? JovxColors.warmAccent : JovxColors.mintSoft;
    final foreground =
        value ? JovxColors.evergreen : JovxColors.emerald;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius:
            BorderRadius.circular(JovxRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 14,
              color: foreground,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

Color storeStatusColor(String status) {
  return switch (status) {
    'completed' || 'delivered' || 'ready' || 'accepted' =>
      JovxColors.success,
    'cancelled' || 'failed' || 'expired' =>
      JovxColors.error,
    'preparing' ||
    'processing' ||
    'assigned' ||
    'picked_up' ||
    'in_transit' ||
    'arrived' ||
    'out_for_delivery' =>
      JovxColors.warning,
    _ => JovxColors.emerald,
  };
}

class StoreStatusPill extends StatelessWidget {
  final String status;
  final String? label;

  const StoreStatusPill({
    super.key,
    required this.status,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final color = storeStatusColor(status);
    return JovxStatusPill(
      label: label ?? storeStatusLabel(status),
      foreground: color,
      background: color.withValues(alpha: .10),
      fontSize: 11,
    );
  }
}
