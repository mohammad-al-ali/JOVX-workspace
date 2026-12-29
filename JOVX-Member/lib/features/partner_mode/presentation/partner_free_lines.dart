import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_sell_controller.dart';

/// The invoice's lines for what is not in the store: a service or an unlisted product.
class PartnerFreeLines extends StatelessWidget {
  const PartnerFreeLines({super.key, required this.controller});
  final PartnerInvoiceController controller;

  Future<void> _add(BuildContext context) async {
    final line = await showDialog<PartnerFreeLine>(
      context: context,
      builder: (_) => Directionality(
        textDirection: jovxTextDirection,
        child: _FreeLineDialog(minimumDiscountPercent: controller.scan.minimumDiscountPercent),
      ),
    );
    if (line != null) controller.addFreeLine(line);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, line) in controller.freeLines.indexed)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(JovxRadii.md),
            border: Border.all(color: JovxColors.emerald),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(line.name, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      '${JovxCurrency.format(controller.approxFreeNet(line))} ${JovxPartnerHomeStrings.currencyUnit}',
                      style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('free-remove-$index'),
                tooltip: JovxPartnerSalesStrings.removeLine,
                onPressed: controller.submitting ? null : () => controller.removeFreeLine(index),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      OutlinedButton.icon(
        key: const Key('free-add'),
        onPressed: controller.submitting ? null : () => _add(context),
        icon: const Icon(Icons.add),
        label: Text(JovxPartnerSalesStrings.addFreeLine),
      ),
    ],
  );
}

class _FreeLineDialog extends StatefulWidget {
  const _FreeLineDialog({required this.minimumDiscountPercent});
  final num minimumDiscountPercent;

  @override
  State<_FreeLineDialog> createState() => _FreeLineDialogState();
}

class _FreeLineDialogState extends State<_FreeLineDialog> {
  late final String _minimum = widget.minimumDiscountPercent % 1 == 0
      ? widget.minimumDiscountPercent.toInt().toString()
      : widget.minimumDiscountPercent.toString();
  final _name = TextEditingController();
  final _gross = TextEditingController();
  late final _percent = TextEditingController(text: _minimum);
  final _points = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _gross.dispose();
    _percent.dispose();
    _points.dispose();
    super.dispose();
  }

  /// The line as typed, or null while it cannot be sent. An empty percent or empty points
  /// mean the server's minimum.
  PartnerFreeLine? get _line {
    final name = _name.text.trim();
    final gross = int.tryParse(_gross.text.trim());
    final percentText = _percent.text.trim().replaceAll(',', '.');
    final percent = percentText.isEmpty ? null : num.tryParse(percentText);
    final pointsText = _points.text.trim();
    final points = pointsText.isEmpty ? null : int.tryParse(pointsText);
    if (name.isEmpty || gross == null || gross <= 0) return null;
    if (percentText.isNotEmpty && percent == null) return null;
    if (pointsText.isNotEmpty && points == null) return null;
    return PartnerFreeLine(name: name, gross: gross, discountPercent: percent, points: points);
  }

  InputDecoration _deco(String label, {String? help}) => InputDecoration(
    labelText: label,
    helperText: help,
    helperMaxLines: 3,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(JovxPartnerSalesStrings.freeTitle),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('free-name'),
            controller: _name,
            maxLength: 200,
            onChanged: (_) => setState(() {}),
            decoration: _deco(JovxPartnerSalesStrings.freeName),
          ),
          TextField(
            key: const Key('free-gross'),
            controller: _gross,
            keyboardType: TextInputType.number,
            inputFormatters: [const JovxDigitsInputFormatter()],
            textDirection: TextDirection.ltr,
            onChanged: (_) => setState(() {}),
            decoration: _deco(JovxPartnerSalesStrings.grossLabel),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('free-percent'),
            controller: _percent,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [const JovxDigitsInputFormatter.decimal()],
            textDirection: TextDirection.ltr,
            onChanged: (_) => setState(() {}),
            decoration: _deco(JovxPartnerSalesStrings.percentLabel, help: JovxPartnerSalesStrings.percentHelp(_minimum)),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('free-points'),
            controller: _points,
            keyboardType: TextInputType.number,
            inputFormatters: [const JovxDigitsInputFormatter()],
            textDirection: TextDirection.ltr,
            onChanged: (_) => setState(() {}),
            decoration: _deco(JovxPartnerSalesStrings.pointsLabel, help: JovxPartnerSalesStrings.pointsHelp),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(JovxPartnerSalesStrings.back)),
      FilledButton(
        key: const Key('free-add-confirm'),
        onPressed: _line == null ? null : () => Navigator.pop(context, _line),
        child: Text(JovxPartnerSalesStrings.addLine),
      ),
    ],
  );
}
