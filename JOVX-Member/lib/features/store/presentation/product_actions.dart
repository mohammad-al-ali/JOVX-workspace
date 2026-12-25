import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_whatsapp_button.dart';
import '../../partners/presentation/widgets/show_store_button.dart';

/// The product page's two buttons, right under the picture (owner decision
/// 2026-12-24): WhatsApp to the partner, then the store. A button that has
/// nothing to open is not shown and the other one takes the whole row.
class ProductActions extends StatelessWidget {
  /// The store is still being read, so its WhatsApp number is not known: a
  /// quiet box keeps the button's place and nothing jumps under a finger.
  final bool loading;

  /// Null: the partner has no contact number.
  final VoidCallback? onWhatsapp;

  /// Null: the member is already in that store.
  final Future<bool> Function(BuildContext context)? onShowStore;

  const ProductActions({
    super.key,
    required this.loading,
    this.onWhatsapp,
    this.onShowStore,
  });

  @override
  Widget build(BuildContext context) {
    final buttons = [
      if (onWhatsapp != null)
        JovxWhatsappButton(
          key: const Key('product-whatsapp'),
          onPressed: onWhatsapp,
        )
      else if (loading)
        const _WhatsappPlace(),
      if (onShowStore != null)
        ShowStoreButton(
          key: const Key('product-show-store'),
          open: onShowStore!,
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: JovxSpacing.sm),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, button) in buttons.indexed) ...[
              if (index > 0) const SizedBox(width: JovxSpacing.xs),
              Expanded(child: button),
            ],
          ],
        ),
      ),
    );
  }
}

class _WhatsappPlace extends StatelessWidget {
  const _WhatsappPlace();

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('product-whatsapp-loading'),
    constraints: const BoxConstraints(
      minHeight: JovxComponentMetrics.buttonHeight,
    ),
    decoration: BoxDecoration(
      color: JovxColors.lightGray,
      borderRadius: BorderRadius.circular(JovxRadii.md),
    ),
  );
}
