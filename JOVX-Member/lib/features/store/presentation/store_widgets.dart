import 'package:flutter/material.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_status_pill.dart';

/// Store API fields are whole Syrian pounds (`*_syp`), not the legacy
/// hundredth-pound ledger units used by membership/savings endpoints.
String storeMoney(int value) => '${JovxCurrency.formatNumber(value)} ل.س';

String storeStatusLabel(String status) {
  const labels = {
    'pending_payment': 'بانتظار الدفع',
    'paid': 'تم الدفع',
    'processing': 'قيد التنفيذ',
    'completed': 'مكتمل',
    'cancelled': 'ملغي',
    'awaiting_payment': 'بانتظار الدفع',
    'pending': 'بانتظار القبول',
    'accepted': 'تم القبول',
    'preparing': 'قيد التجهيز',
    'ready': 'جاهز',
    'out_for_delivery': 'قيد التنفيذ',
    'assigned': 'قيد المتابعة',
    'picked_up': 'قيد التسليم',
    'in_transit': 'في الطريق',
    'arrived': 'بانتظار الاستلام',
    'delivered': 'تم التسليم',
  };
  return labels[status] ?? status;
}


String storePaymentMethodLabel(String method) {
  switch (method) {
    case 'cash_on_pickup':
      return 'الدفع عند الاستلام';
    case 'cash_on_delivery':
      return 'دفع نقدي';
    case 'sham_cash':
      return 'Sham Cash';
    case 'points':
      return 'النقاط';
    default:
      return method.isEmpty ? '—' : method;
  }
}

String storePaymentStatusLabel(
  String status, {
  String method = '',
}) {
  if (status == 'test_confirmed') return 'دفع تجريبي — ليس تحصيلًا فعليًا';
  if (status == 'confirmed') {
    return 'تم الدفع';
  }
  if (status == 'expired') {
    return 'انتهت مهلة الدفع';
  }
  if (status == 'failed') {
    return 'فشل الدفع';
  }
  if (status == 'refunded') {
    return 'تمت إعادة المبلغ';
  }
  if (status == 'pending' &&
      (method == 'cash_on_pickup' ||
          method == 'cash_on_delivery')) {
    return 'يتم الدفع عند التسليم';
  }
  if (status == 'pending') {
    return 'بانتظار الدفع';
  }
  return status;
}

String fulfillmentLabel(String method) {
  switch (method) {
    case 'delivery':
      return 'طلب سابق';
    case 'digital':
      return 'تسليم رقمي';
    case 'both':
      return 'استلام من الفرع';
    default:
      return 'استلام';
  }
}

IconData fulfillmentIcon(String method) {
  switch (method) {
    case 'delivery':
      return Icons.shopping_bag_outlined;
    case 'digital':
      return Icons.bolt_outlined;
    default:
      return Icons.storefront_outlined;
  }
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
