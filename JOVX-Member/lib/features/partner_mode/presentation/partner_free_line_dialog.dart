import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_dialog_field.dart';
import 'partner_invoice_lines.dart';
import 'partner_sell_controller.dart';

/// A service, or a product the store does not list. Typing the amount is enough: the
/// discount and the points agreed with the administration fill in by themselves, and the
/// seller may type any others. Pops with the line.
class PartnerFreeLineDialog extends StatefulWidget {
  const PartnerFreeLineDialog({super.key, required this.controller, this.line});
  final PartnerInvoiceController controller;

  /// The line being changed; null for a new one.
  final PartnerFreeLine? line;

  @override
  State<PartnerFreeLineDialog> createState() => _PartnerFreeLineDialogState();
}

class _PartnerFreeLineDialogState extends State<PartnerFreeLineDialog> {
  PartnerInvoiceController get _c => widget.controller;
  late final _name = TextEditingController(text: widget.line?.name);
  late final _gross = TextEditingController(text: widget.line?.gross.toString());
  late final _percent = TextEditingController(
    text: partnerPercent(widget.line?.discountPercent ?? _c.scan.minimumDiscountPercent),
  );
  late final _points = TextEditingController(
    text: switch (widget.line) {
      final line? => _c.approxFreePoints(line)?.toString(),
      null => null,
    },
  );

  /// The points follow the amount until the seller types some.
  late bool _ownPoints = widget.line?.points != null;

  @override
  void dispose() {
    _name.dispose();
    _gross.dispose();
    _percent.dispose();
    _points.dispose();
    super.dispose();
  }

  void _grossTyped(String _) => setState(() {
    if (_ownPoints) return;
    final gross = int.tryParse(_gross.text);
    _points.text = gross == null ? '' : _c.agreedPoints(gross)?.toString() ?? '';
  });

  /// An emptied discount is none at all, as it looks.
  num? get _typedPercent {
    final text = _percent.text.trim();
    final percent = text.isEmpty ? 0 : num.tryParse(text);
    return percent == null || percent > 100 ? null : num.parse(percent.toStringAsFixed(2));
  }

  /// The line as typed, or null while it has no amount or an impossible discount.
  PartnerFreeLine? get _line {
    final gross = int.tryParse(_gross.text);
    final percent = _typedPercent;
    if (gross == null || gross <= 0 || percent == null) return null;
    final name = _name.text.trim();
    return PartnerFreeLine(
      name: name.isEmpty ? JovxPartnerSalesStrings.freeDefaultName : name,
      gross: gross,
      discountPercent: percent,
      // Left alone, they are the server's to count.
      points: _ownPoints ? int.tryParse(_points.text) ?? 0 : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final line = _line;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: Text(JovxPartnerSalesStrings.freeTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PartnerDialogField(
              fieldKey: const Key('free-name'),
              label: JovxPartnerSalesStrings.freeName,
              controller: _name,
              kind: PartnerFieldKind.text,
              hint: JovxPartnerSalesStrings.freeDefaultName,
              autofocus: widget.line == null,
              maxLength: 200,
              onChanged: (_) {},
            ),
            PartnerDialogField(
              fieldKey: const Key('free-gross'),
              label: JovxPartnerSalesStrings.grossLabel,
              controller: _gross,
              onChanged: _grossTyped,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: PartnerDialogField(
                    fieldKey: const Key('free-percent'),
                    label: JovxPartnerSalesStrings.percentLabel,
                    controller: _percent,
                    kind: PartnerFieldKind.decimal,
                    error: _typedPercent == null ? JovxPartnerSalesStrings.percentRange : null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PartnerDialogField(
                    fieldKey: const Key('free-points'),
                    label: JovxPartnerSalesStrings.pointsField,
                    controller: _points,
                    onChanged: (_) => setState(() => _ownPoints = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _MemberPays(amount: line == null ? 0 : _c.approxFreeNet(line)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(JovxPartnerSalesStrings.back)),
        FilledButton(
          key: const Key('free-add-confirm'),
          onPressed: line == null ? null : () => Navigator.pop(context, line),
          child: Text(widget.line == null ? JovxPartnerSalesStrings.addLine : JovxPartnerSalesStrings.save),
        ),
      ],
    );
  }
}

class _MemberPays extends StatelessWidget {
  const _MemberPays({required this.amount});
  final int amount;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('free-net'),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(color: JovxColors.successSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
    child: Row(
      children: [
        Expanded(
          child: Text(
            JovxPartnerSalesStrings.memberPays,
            style: JovxTypography.label.copyWith(color: JovxColors.ink, fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          partnerMoney(amount),
          style: JovxTypography.cardTitle.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
