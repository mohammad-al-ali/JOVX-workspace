import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import 'partner_free_lines.dart';
import 'partner_invoice_lines.dart';
import 'partner_sell_controller.dart';

/// The last look before the sale: only what was chosen, still editable, and what
/// confirming means.
class PartnerInvoiceReview extends StatelessWidget {
  const PartnerInvoiceReview({super.key, required this.controller, required this.header});

  final PartnerInvoiceController controller;
  final Widget header;

  @override
  Widget build(BuildContext context) => ListView(
    key: const Key('invoice-review'),
    padding: const EdgeInsets.all(16),
    children: [
      header,
      const SizedBox(height: 14),
      for (final (product, _) in controller.chosen)
        PartnerInvoiceProductTile(key: ValueKey(product.id), product: product, controller: controller, total: true),
      for (final index in Iterable<int>.generate(controller.freeLines.length))
        PartnerFreeLineTile(controller: controller, index: index),
      const SizedBox(height: 4),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
        child: Text(JovxPartnerSalesStrings.confirmBody, style: JovxTypography.caption),
      ),
    ],
  );
}
