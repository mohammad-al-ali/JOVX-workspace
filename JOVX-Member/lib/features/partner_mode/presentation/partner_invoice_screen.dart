import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_sell_controller.dart';

String _money(int v) => '${JovxCurrency.format(v)} ${JovxPartnerHomeStrings.currencyUnit}';

/// One invoice for one scanned member. Pops with the receipt (a `PartnerSaleItem`) once
/// the server has recorded the sale.
class PartnerInvoiceScreen extends StatefulWidget {
  const PartnerInvoiceScreen({
    super.key,
    required this.repository,
    required this.scan,
    required this.canSellProducts,
    required this.canSellFree,
    this.clock,
  });

  final PartnerSalesRepository repository;
  final PartnerMemberScan scan;
  final bool canSellProducts;
  final bool canSellFree;
  final DateTime Function()? clock;

  @override
  State<PartnerInvoiceScreen> createState() => _PartnerInvoiceScreenState();
}

class _PartnerInvoiceScreenState extends State<PartnerInvoiceScreen> {
  late final PartnerInvoiceController _c = PartnerInvoiceController(
    repository: widget.repository,
    scan: widget.scan,
    canSellProducts: widget.canSellProducts,
    canSellFree: widget.canSellFree,
    clock: widget.clock,
  )..loadProducts();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _c.tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_c.canSubmit) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(JovxPartnerSalesStrings.confirmTitle),
          content: const Text(JovxPartnerSalesStrings.confirmBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(JovxPartnerSalesStrings.back)),
            FilledButton(
              key: const Key('confirm-sale'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(JovxPartnerSalesStrings.confirm),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final receipt = await _c.submit();
    if (receipt != null && mounted) Navigator.of(context).pop(receipt);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: const JovxMemberBar(title: JovxPartnerSalesStrings.invoiceTitle),
    body: ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final both = widget.canSellProducts && widget.canSellFree;
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _MemberCard(scan: widget.scan, left: _c.left, expired: _c.expired),
                  if (_c.expired)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(JovxPartnerSalesStrings.expiredNotice, style: TextStyle(color: JovxColors.error)),
                    ),
                  if (both) ...[const SizedBox(height: 14), _KindSwitch(controller: _c)],
                  const SizedBox(height: 14),
                  if (_c.kind == PartnerInvoiceKind.products) _ProductsPart(controller: _c) else _FreePart(controller: _c),
                ],
              ),
            ),
            _Bar(controller: _c, onConfirm: _confirm),
          ],
        );
      },
    ),
  );
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.scan, required this.left, required this.expired});
  final PartnerMemberScan scan;
  final Duration left;
  final bool expired;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      border: Border.all(color: JovxColors.lightGray),
    ),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(color: JovxColors.mintSoft, shape: BoxShape.circle),
          child: const Icon(Icons.verified_user_rounded, color: JovxColors.emerald),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                scan.memberName,
                key: const Key('invoice-member'),
                style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              Text(
                [scan.memberNumber, scan.maskedCard].where((e) => e.isNotEmpty).join('  •  '),
                textDirection: TextDirection.ltr,
                style: JovxTypography.caption.copyWith(color: JovxColors.gray),
              ),
            ],
          ),
        ),
        Column(
          children: [
            Text(JovxPartnerSalesStrings.timeLeft, style: JovxTypography.caption.copyWith(color: JovxColors.gray, fontSize: 10)),
            Text(
              expired ? JovxPartnerSalesStrings.expired : '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}',
              key: const Key('invoice-timer'),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: expired || left.inSeconds < 60 ? JovxColors.error : JovxColors.evergreen,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _KindSwitch extends StatelessWidget {
  const _KindSwitch({required this.controller});
  final PartnerInvoiceController controller;

  @override
  Widget build(BuildContext context) => SegmentedButton<PartnerInvoiceKind>(
    key: const Key('invoice-kind'),
    segments: const [
      ButtonSegment(value: PartnerInvoiceKind.products, label: Text(JovxPartnerSalesStrings.kindProducts)),
      ButtonSegment(value: PartnerInvoiceKind.free, label: Text(JovxPartnerSalesStrings.kindFree)),
    ],
    selected: {controller.kind},
    onSelectionChanged: controller.submitting ? null : (s) => controller.selectKind(s.first),
  );
}

class _ProductsPart extends StatelessWidget {
  const _ProductsPart({required this.controller});
  final PartnerInvoiceController controller;

  @override
  Widget build(BuildContext context) {
    final products = controller.products;
    if (products == null) {
      return controller.productsError != null
          ? JovxErrorState(message: controller.productsError!, onRetry: controller.loadProducts)
          : const JovxSkeletonBar(height: 140, radius: 18);
    }
    if (products.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
        child: const Text(JovxPartnerSalesStrings.noProducts),
      );
    }
    return Column(children: [for (final p in products) _ProductTile(product: p, controller: controller)]);
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product, required this.controller});
  final PartnerSellableProduct product;
  final PartnerInvoiceController controller;

  @override
  Widget build(BuildContext context) {
    final q = controller.quantities[product.id] ?? 0;
    final p = product;
    final busy = controller.submitting;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: q > 0 ? JovxColors.emerald : JovxColors.lightGray),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  '${JovxPartnerSalesStrings.memberPrice(_money(p.memberPrice))} • ${JovxPartnerSalesStrings.pointsEach(JovxCurrency.format(p.points))}',
                  style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                ),
                if (p.price != p.memberPrice)
                  Text(
                    _money(p.price),
                    style: JovxTypography.caption.copyWith(color: JovxColors.gray, decoration: TextDecoration.lineThrough),
                  ),
                if (p.stock != null)
                  Text(
                    p.outOfStock ? JovxPartnerSalesStrings.outOfStock : JovxPartnerSalesStrings.stock(p.stock!),
                    style: JovxTypography.caption.copyWith(color: p.outOfStock ? JovxColors.error : JovxColors.gray),
                  ),
              ],
            ),
          ),
          IconButton(
            key: ValueKey('minus-${p.id}'),
            onPressed: q == 0 || busy ? null : () => controller.change(p, -1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('$q', key: ValueKey('qty-${p.id}'), style: const TextStyle(fontWeight: FontWeight.w800)),
          IconButton(
            key: ValueKey('plus-${p.id}'),
            onPressed: p.outOfStock || busy || (p.stock != null && q >= p.stock!) ? null : () => controller.change(p, 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }
}

class _FreePart extends StatelessWidget {
  const _FreePart({required this.controller});
  final PartnerInvoiceController controller;

  @override
  Widget build(BuildContext context) {
    final busy = controller.submitting;
    final min = controller.scan.minimumDiscountPercent;
    final minText = min % 1 == 0 ? min.toInt().toString() : min.toString();
    InputDecoration deco(String label, {String? help}) => InputDecoration(
      labelText: label,
      helperText: help,
      helperMaxLines: 2,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('free-gross'),
          enabled: !busy,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textDirection: TextDirection.ltr,
          onChanged: controller.setGross,
          decoration: deco(JovxPartnerSalesStrings.grossLabel),
        ),
        const SizedBox(height: 14),
        TextFormField(
          key: const Key('free-percent'),
          initialValue: controller.percentText,
          enabled: !busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          textDirection: TextDirection.ltr,
          onChanged: controller.setPercent,
          decoration: deco(JovxPartnerSalesStrings.percentLabel, help: JovxPartnerSalesStrings.percentHelp(minText)),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const Key('free-points'),
          enabled: !busy,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textDirection: TextDirection.ltr,
          onChanged: controller.setPoints,
          decoration: deco(JovxPartnerSalesStrings.pointsLabel, help: JovxPartnerSalesStrings.pointsHelp),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.controller, required this.onConfirm});
  final PartnerInvoiceController controller;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final net = controller.approxNet;
    final free = controller.kind == PartnerInvoiceKind.free;
    return Material(
      elevation: 8,
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (controller.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(controller.error!, key: const Key('invoice-error'), style: const TextStyle(color: JovxColors.error)),
                ),
              if (net != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          free ? JovxPartnerSalesStrings.approxNet : JovxPartnerSalesStrings.cartTotal,
                          style: JovxTypography.body.copyWith(color: JovxColors.gray),
                        ),
                      ),
                      Text(
                        _money(net),
                        key: const Key('invoice-net'),
                        style: JovxTypography.numericDisplay.copyWith(color: JovxColors.evergreen, fontSize: 22),
                      ),
                    ],
                  ),
                ),
              if (net != null && free)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(JovxPartnerSalesStrings.approxNote, style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
                ),
              FilledButton(
                key: const Key('invoice-submit'),
                onPressed: controller.canSubmit ? onConfirm : null,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: JovxColors.evergreen),
                child: Text(controller.submitting ? JovxPartnerSalesStrings.saving : JovxPartnerSalesStrings.confirmSale),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
