import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_free_line_dialog.dart';
import 'partner_invoice_lines.dart';
import 'partner_sell_controller.dart';

/// Asks for what is not in the store (a service or an unlisted product) and puts it on
/// the invoice.
Future<void> addPartnerFreeLine(BuildContext context, PartnerInvoiceController controller) async {
  final line = await _askFreeLine(context, controller);
  if (line != null) controller.addFreeLine(line);
}

/// Opens a line already on the invoice to change any part of it.
Future<void> editPartnerFreeLine(BuildContext context, PartnerInvoiceController controller, int index) async {
  final line = await _askFreeLine(context, controller, controller.freeLines[index]);
  if (line != null) controller.replaceFreeLine(index, line);
}

Future<PartnerFreeLine?> _askFreeLine(
  BuildContext context,
  PartnerInvoiceController controller, [
  PartnerFreeLine? line,
]) => showDialog<PartnerFreeLine>(
  context: context,
  builder: (_) => Directionality(
    textDirection: jovxTextDirection,
    child: PartnerFreeLineDialog(controller: controller, line: line),
  ),
);

/// The free lines and their add button, for a seller who does not sell products.
class PartnerFreeLines extends StatelessWidget {
  const PartnerFreeLines({super.key, required this.controller});
  final PartnerInvoiceController controller;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final index in Iterable<int>.generate(controller.freeLines.length))
        PartnerFreeLineTile(controller: controller, index: index),
      OutlinedButton.icon(
        key: const Key('free-add'),
        onPressed: controller.submitting ? null : () => addPartnerFreeLine(context, controller),
        icon: const Icon(Icons.add),
        label: Text(JovxPartnerSalesStrings.addFreeLine),
      ),
    ],
  );
}

class PartnerFreeLineTile extends StatelessWidget {
  const PartnerFreeLineTile({super.key, required this.controller, required this.index});
  final PartnerInvoiceController controller;
  final int index;

  @override
  Widget build(BuildContext context) {
    final line = controller.freeLines[index];
    void remove() {
      controller.removeFreeLine(index);
      showJovxSnack(
        context,
        JovxPartnerSalesStrings.removed(line.name),
        action: SnackBarAction(label: JovxPartnerSalesStrings.undo, onPressed: () => controller.addFreeLine(line)),
      );
    }

    final onRemove = controller.submitting ? null : remove;
    return PartnerInvoiceLineBox(
      chosen: true,
      checkKey: ValueKey('free-check-$index'),
      onCheck: onRemove,
      tapKey: ValueKey('free-line-$index'),
      tapLabel: JovxPartnerSalesStrings.editLine(line.name),
      onTap: controller.submitting ? null : () => editPartnerFreeLine(context, controller, index),
      editable: true,
      picture: const PartnerInvoiceIconSquare(icon: Icons.receipt_long_outlined),
      title: line.name,
      details: [
        Text(
          partnerMoney(controller.approxFreeNet(line)),
          style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
        ),
        PartnerLineTerms(
          percent: line.discountPercent ?? controller.scan.minimumDiscountPercent,
          points: controller.approxFreePoints(line),
        ),
      ],
      trailing: IconButton(
        key: ValueKey('free-remove-$index'),
        tooltip: JovxPartnerSalesStrings.removeLine,
        onPressed: onRemove,
        icon: const Icon(Icons.delete_outline),
      ),
    );
  }
}
