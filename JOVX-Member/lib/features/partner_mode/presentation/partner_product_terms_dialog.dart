import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/localization/jovx_l10n.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_dialog_field.dart';
import 'partner_invoice_lines.dart';
import 'partner_sell_controller.dart';

/// Changes what one piece of a product costs this buyer, and the points it gives.
Future<void> editPartnerProductTerms(
  BuildContext context,
  PartnerInvoiceController controller,
  PartnerSellableProduct product,
) => showDialog<void>(
  context: context,
  builder: (_) => Directionality(
    textDirection: jovxTextDirection,
    child: _ProductTermsDialog(controller: controller, product: product),
  ),
);

class _ProductTermsDialog extends StatefulWidget {
  const _ProductTermsDialog({required this.controller, required this.product});
  final PartnerInvoiceController controller;
  final PartnerSellableProduct product;

  @override
  State<_ProductTermsDialog> createState() => _ProductTermsDialogState();
}

class _ProductTermsDialogState extends State<_ProductTermsDialog> {
  PartnerSellableProduct get _p => widget.product;
  late final _price = TextEditingController(text: '${widget.controller.priceOf(_p)}');
  late final _percent = TextEditingController(text: _percentOf(widget.controller.priceOf(_p)));
  late final _points = TextEditingController(text: '${widget.controller.pointsOf(_p)}');

  @override
  void dispose() {
    _price.dispose();
    _percent.dispose();
    _points.dispose();
    super.dispose();
  }

  String _percentOf(int price) => partnerPercent((_p.price - price) * 100 / _p.price);

  /// The price and the percent are one value shown two ways. The price is what is sent, so
  /// the member pays exactly what the seller reads here.
  void _priceTyped(String text) => setState(() {
    final price = int.tryParse(text);
    _percent.text = price == null || price > _p.price ? '' : _percentOf(price);
  });

  void _percentTyped(String text) => setState(() {
    final percent = num.tryParse(text);
    _price.text = percent == null || percent > 100 ? '' : '${(_p.price * (100 - percent) / 100).round()}';
  });

  String? get _priceError {
    final price = int.tryParse(_price.text);
    if (price == null) return JovxFieldStrings.required;
    return price > _p.memberPrice
        ? JovxPartnerSalesStrings.priceAtMost(partnerMoney(_p.memberPrice))
        : null;
  }

  String? get _pointsError {
    final points = int.tryParse(_points.text);
    if (points == null) return JovxFieldStrings.required;
    if (points > JovxFieldRules.maxUnitPoints) return JovxFieldStrings.atMost(JovxFieldRules.maxUnitPoints);
    return points < _p.points
        ? JovxPartnerSalesStrings.pointsAtLeast(JovxCurrency.format(_p.points))
        : null;
  }

  PartnerProductTerms? get _terms {
    final price = int.tryParse(_price.text), points = int.tryParse(_points.text);
    if (price == null || points == null || _priceError != null || _pointsError != null) return null;
    return PartnerProductTerms(memberPrice: price, points: points);
  }

  void _save(PartnerProductTerms? terms) {
    widget.controller.setTerms(_p, terms);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final terms = _terms;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: Text(_p.name),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              JovxPartnerSalesStrings.priceBefore(partnerMoney(_p.price)),
              style: JovxTypography.bodyStrong.copyWith(color: JovxColors.charcoal),
            ),
            if ((widget.controller.quantities[_p.id] ?? 0) > 1)
              Text(JovxPartnerSalesStrings.perPiece, style: JovxTypography.body.copyWith(color: JovxColors.charcoal)),
            PartnerDialogField(
              fieldKey: const Key('terms-price'),
              label: JovxPartnerSalesStrings.priceAfter,
              controller: _price,
              maxDigits: 13,
              onChanged: _priceTyped,
              error: _priceError,
            ),
            PartnerDialogField(
              fieldKey: const Key('terms-percent'),
              label: JovxPartnerSalesStrings.percentLabel,
              controller: _percent,
              kind: PartnerFieldKind.decimal,
              error: (num.tryParse(_percent.text) ?? 0) > 100 ? JovxPartnerSalesStrings.percentRange : null,
              onChanged: _percentTyped,
            ),
            PartnerDialogField(
              fieldKey: const Key('terms-points'),
              label: JovxPartnerSalesStrings.pointsField,
              controller: _points,
              maxDigits: 10,
              onChanged: (_) => setState(() {}),
              error: _pointsError,
            ),
            if (widget.controller.terms.containsKey(_p.id))
              TextButton(
                key: const Key('terms-restore'),
                onPressed: () => _save(null),
                child: Text(JovxPartnerSalesStrings.restoreTerms),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(JovxPartnerSalesStrings.back)),
        FilledButton(
          key: const Key('terms-save'),
          onPressed: terms == null ? null : () => _save(terms),
          child: Text(JovxPartnerSalesStrings.save),
        ),
      ],
    );
  }
}
