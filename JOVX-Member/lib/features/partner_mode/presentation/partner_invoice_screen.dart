import 'dart:async';

import 'package:flutter/material.dart';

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
import 'partner_free_lines.dart';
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
      builder: (context, _) => Column(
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
                const SizedBox(height: 14),
                if (widget.canSellProducts) _ProductsPart(controller: _c),
                if (widget.canSellFree) ...[
                  const _SectionTitle(JovxPartnerSalesStrings.freeTitle),
                  PartnerFreeLines(controller: _c),
                ],
              ],
            ),
          ),
          _Bar(controller: _c, onConfirm: _confirm),
        ],
      ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 8),
    child: Text(text, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w800)),
  );
}

/// The store's products: what the member asked for first, then the rest.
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
    final cart = controller.fromCart;
    final gone = controller.unavailable;
    final others = controller.otherProducts;
    final hasCart = cart.isNotEmpty || gone.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasCart) ...[
          const _SectionTitle(JovxPartnerSalesStrings.cartTitle),
          for (final p in cart) _ProductTile(product: p, controller: controller),
          for (final line in gone) _UnavailableTile(line: line),
          if (others.isNotEmpty) const _SectionTitle(JovxPartnerSalesStrings.otherProducts),
        ],
        for (final p in others) _ProductTile(product: p, controller: controller),
        if (products.isEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
            child: const Text(JovxPartnerSalesStrings.noProducts),
          ),
      ],
    );
  }
}

class _UnavailableTile extends StatelessWidget {
  const _UnavailableTile({required this.line});
  final PartnerCartLine line;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('gone-${line.productId}'),
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(color: JovxColors.lightGray, borderRadius: BorderRadius.circular(JovxRadii.md)),
    child: Row(
      children: [
        Expanded(child: Text(line.name, style: JovxTypography.label.copyWith(color: JovxColors.gray))),
        Text(JovxPartnerSalesStrings.unavailable, style: JovxTypography.caption.copyWith(color: JovxColors.error)),
      ],
    ),
  );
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
    final asked = controller.requested(p.id);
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
                if (asked != null)
                  Text(
                    JovxPartnerSalesStrings.requested(asked),
                    key: ValueKey('asked-${p.id}'),
                    style: JovxTypography.caption.copyWith(color: JovxColors.emerald),
                  ),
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
                if (controller.aboveStock(p))
                  Text(
                    JovxPartnerSalesStrings.aboveStock,
                    key: ValueKey('above-stock-${p.id}'),
                    style: JovxTypography.caption.copyWith(color: JovxColors.error),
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
            onPressed: busy ? null : () => controller.change(p, 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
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
    final approximate = controller.freeLines.isNotEmpty;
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
                          approximate ? JovxPartnerSalesStrings.approxNet : JovxPartnerSalesStrings.cartTotal,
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
              if (net != null && approximate)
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
