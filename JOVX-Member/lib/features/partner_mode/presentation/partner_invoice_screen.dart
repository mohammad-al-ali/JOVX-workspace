import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_l10n.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_invoice_lines.dart';
import 'partner_invoice_picker.dart';
import 'partner_invoice_review.dart';
import 'partner_sell_controller.dart';

/// One invoice for one scanned member, in two steps: fill it, then look it over and
/// confirm. Pops with the receipt (a `PartnerSaleItem`) once the server has recorded
/// the sale.
class PartnerInvoiceScreen extends StatefulWidget {
  const PartnerInvoiceScreen({
    super.key,
    required this.repository,
    required this.scan,
    required this.canSellProducts,
    required this.canSellFree,
    this.pointsPercent,
  });

  final PartnerSalesRepository repository;
  final PartnerMemberScan scan;
  final bool canSellProducts;
  final bool canSellFree;
  final num? pointsPercent;

  @override
  State<PartnerInvoiceScreen> createState() => _PartnerInvoiceScreenState();
}

class _PartnerInvoiceScreenState extends State<PartnerInvoiceScreen> {
  late final PartnerInvoiceController _c = PartnerInvoiceController(
    repository: widget.repository,
    scan: widget.scan,
    canSellProducts: widget.canSellProducts,
    canSellFree: widget.canSellFree,
    pointsPercent: widget.pointsPercent,
  )..loadProducts();
  bool _reviewing = false;

  /// The seller pressed "review" with nothing on the invoice.
  bool _askedToAdd = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_follow);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// An invoice emptied during the review goes back to the products.
  void _follow() {
    final empty = _c.pieces == 0;
    if (_reviewing && empty || _askedToAdd && !empty) {
      setState(() {
        if (empty) _reviewing = false;
        _askedToAdd = false;
      });
    }
  }

  void _review() {
    FocusManager.instance.primaryFocus?.unfocus();
    _c.arrange();
    setState(() {
      _reviewing = _c.pieces > 0;
      _askedToAdd = !_reviewing;
    });
  }

  Future<void> _confirm() async {
    final receipt = await _c.submit();
    if (receipt != null && mounted) Navigator.of(context).pop(receipt);
  }

  /// Back from the review returns to the products. Back from the products leaves the sale,
  /// after asking when the seller's choices would be lost.
  Future<void> _back(bool didPop) async {
    if (didPop || _c.submitting) return;
    if (_reviewing) return setState(() => _reviewing = false);
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: jovxTextDirection,
        child: AlertDialog(
          title: Text(JovxPartnerSalesStrings.leaveTitle),
          content: Text(JovxPartnerSalesStrings.leaveBody),
          actions: [
            TextButton(
              key: const Key('invoice-leave'),
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: JovxColors.error),
              child: Text(JovxPartnerSalesStrings.leave),
            ),
            FilledButton(
              key: const Key('invoice-stay'),
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(JovxPartnerSalesStrings.leaveStay),
            ),
          ],
        ),
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _c,
    builder: (context, child) => PopScope(
      canPop: !_reviewing && !_c.submitting && !(_c.touched && _c.pieces > 0),
      onPopInvokedWithResult: (didPop, _) => _back(didPop),
      child: child!,
    ),
    child: Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: _reviewing ? JovxPartnerSalesStrings.review : JovxPartnerSalesStrings.invoiceTitle),
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          final member = _MemberCard(scan: widget.scan);
          return Column(
            children: [
              Expanded(
                child: _reviewing
                    ? PartnerInvoiceReview(controller: _c, header: member)
                    : PartnerInvoicePicker(controller: _c, header: member),
              ),
              _Bar(
                controller: _c,
                reviewing: _reviewing,
                message: _askedToAdd ? JovxPartnerSalesStrings.addFirst : _c.error,
                onReview: _review,
                onConfirm: _confirm,
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Whose invoice this is, kept small so the products have the room.
class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.scan});
  final PartnerMemberScan scan;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: JovxColors.mintSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
    child: Row(
      children: [
        const Icon(Icons.verified_user_rounded, color: JovxColors.success, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            scan.memberName,
            key: const Key('invoice-member'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          scan.memberNumber.isNotEmpty ? scan.memberNumber : scan.maskedCard,
          textDirection: TextDirection.ltr,
          style: JovxTypography.caption.copyWith(color: JovxColors.gray),
        ),
      ],
    ),
  );
}

/// Always in sight: how many pieces, what they cost the member, and the next step.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.controller,
    required this.reviewing,
    required this.message,
    required this.onReview,
    required this.onConfirm,
  });

  final PartnerInvoiceController controller;
  final bool reviewing;
  final String? message;
  final VoidCallback onReview;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final net = controller.approxNet;
    final approximate = controller.freeLines.isNotEmpty;
    final gray = JovxTypography.caption.copyWith(color: JovxColors.gray);
    return Material(
      elevation: 8,
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    message!,
                    key: const Key('invoice-error'),
                    style: const TextStyle(color: JovxColors.error),
                  ),
                ),
              if (net != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              approximate ? JovxPartnerSalesStrings.approxNet : JovxPartnerSalesStrings.cartTotal,
                              style: gray,
                            ),
                            Text(
                              JovxPartnerSalesStrings.pieces(controller.pieces),
                              key: const Key('invoice-pieces'),
                              style: gray,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        partnerMoney(net),
                        key: const Key('invoice-net'),
                        style: JovxTypography.numericDisplay.copyWith(color: JovxColors.evergreen, fontSize: 22),
                      ),
                    ],
                  ),
                ),
              if (reviewing && approximate)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(JovxPartnerSalesStrings.approxNote, style: gray),
                ),
              FilledButton(
                key: Key(reviewing ? 'confirm-sale' : 'invoice-submit'),
                onPressed: !reviewing ? onReview : (controller.canSubmit ? onConfirm : null),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: JovxColors.evergreen,
                ),
                child: Text(
                  !reviewing
                      ? JovxPartnerSalesStrings.review
                      : controller.submitting
                      ? JovxPartnerSalesStrings.saving
                      : JovxPartnerSalesStrings.confirmAmount(partnerMoney(net ?? 0)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
