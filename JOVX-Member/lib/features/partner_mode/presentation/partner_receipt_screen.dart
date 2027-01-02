import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/utils/jovx_quantity_text.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../notifications/presentation/refresh_after_push.dart';
import '../domain/partner_home_repository.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_sell_controller.dart';

String _money(int v) => '${JovxCurrency.format(v)} ${JovxPartnerHomeStrings.currencyUnit}';

String _time(DateTime? at) {
  if (at == null) return '';
  final d = at.toUtc().add(const Duration(hours: 3));
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

String _percent(num v) => v.toStringAsFixed(v % 1 == 0 ? 0 : 1);

/// The receipt of a sale, as the server recorded it, with the request to cancel it.
class PartnerReceiptScreen extends StatefulWidget {
  const PartnerReceiptScreen({
    super.key,
    required this.repository,
    required this.sale,
    this.justSold = false,
    this.onNewSale,
    this.onChanged,
  });

  final PartnerSalesRepository repository;
  final PartnerSaleItem sale;
  final bool justSold;

  /// Starts the next customer's sale; null where the receipt is only being looked at.
  final VoidCallback? onNewSale;

  /// The sale changed here (a cancellation was asked for or answered): lists that show it are old.
  final VoidCallback? onChanged;

  @override
  State<PartnerReceiptScreen> createState() => _PartnerReceiptScreenState();
}

class _PartnerReceiptScreenState extends State<PartnerReceiptScreen> with RefreshAfterPush {
  late PartnerSaleItem _sale = widget.sale;
  bool _busy = false;

  /// The member may have answered: a push arrived, or the app is back on screen.
  @override
  Future<void> refreshAfterPush() async {
    if (_sale.cancelled || _sale.cancellation != PartnerCancellationState.pending) return;
    try {
      final fresh = await widget.repository.receipt(_sale.id);
      if (!mounted) return;
      setState(() => _sale = fresh);
      if (fresh.cancellation != PartnerCancellationState.pending) widget.onChanged?.call();
    } catch (_) {
      // The receipt keeps what it shows; the next push or return asks again.
    }
  }

  bool get _canCancel => !_sale.cancelled && _sale.cancellation == PartnerCancellationState.none;

  Future<void> _requestCancel() async {
    final reason = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: jovxTextDirection,
        child: AlertDialog(
          title: Text(JovxPartnerSalesStrings.cancelTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(JovxPartnerSalesStrings.cancelBody),
              const SizedBox(height: 12),
              TextField(
                controller: reason,
                maxLength: 300,
                decoration: InputDecoration(labelText: JovxPartnerSalesStrings.cancelReason, counterText: ''),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(JovxPartnerSalesStrings.back)),
            FilledButton(
              key: const Key('cancel-send'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(JovxPartnerSalesStrings.cancelSend),
            ),
          ],
        ),
      ),
    );
    final text = reason.text;
    reason.dispose();
    if (send != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final updated = await widget.repository.requestCancellation(_sale.id, reason: text);
      if (!mounted) return;
      setState(() => _sale = updated);
      widget.onChanged?.call();
      showJovxSnack(context, JovxPartnerSalesStrings.cancelSent);
    } catch (e) {
      if (mounted) showJovxSnack(context, partnerSaleErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Always in sight, however long the receipt is.
  Widget _next(BuildContext context) {
    void done() => Navigator.of(context).pop();
    final main = FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: JovxColors.evergreen);
    final newSale = widget.onNewSale;
    return Material(
      elevation: 8,
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: newSale == null
              ? FilledButton(
                  key: const Key('receipt-done'),
                  onPressed: done,
                  style: main,
                  child: Text(JovxPartnerSalesStrings.done),
                )
              : Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        key: const Key('receipt-new-sale'),
                        onPressed: newSale,
                        style: main,
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        label: Text(JovxPartnerSalesStrings.newSale),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('receipt-done'),
                        onPressed: done,
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        child: Text(JovxPartnerSalesStrings.done),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  BoxDecoration get _card => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: JovxColors.lightGray),
  );

  @override
  Widget build(BuildContext context) {
    final s = _sale;
    final rows = <(String, String)>[
      (JovxPartnerHomeStrings.member, s.memberName),
      if (s.memberNumber.isNotEmpty) (JovxPartnerHomeStrings.memberNumber, s.memberNumber),
      if (s.storeName.isNotEmpty) (JovxPartnerHomeStrings.store, s.storeName),
      if (s.sellerName.isNotEmpty) (JovxPartnerHomeStrings.seller, s.sellerName),
      (JovxPartnerHomeStrings.date, _time(s.createdAt)),
      (JovxPartnerHomeStrings.gross, _money(s.gross)),
      (
        JovxPartnerHomeStrings.discount,
        s.discountPercent == null ? _money(s.discount) : '${_money(s.discount)} (${JovxPartnerHomeStrings.discountPercent(_percent(s.discountPercent!))})',
      ),
      (JovxPartnerHomeStrings.points, JovxCurrency.format(s.points)),
    ];
    final note = switch (s.cancellation) {
      PartnerCancellationState.pending => JovxPartnerSalesStrings.cancelPending,
      PartnerCancellationState.rejected => JovxPartnerSalesStrings.cancelRejected,
      PartnerCancellationState.expired => JovxPartnerSalesStrings.cancelExpired,
      _ => null,
    };
    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: JovxPartnerSalesStrings.receiptTitle),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (s.stockWarnings.isNotEmpty) ...[
            Container(
              key: const Key('receipt-stock-warning'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: JovxColors.warmSoft,
                borderRadius: BorderRadius.circular(JovxRadii.md),
                border: Border.all(color: JovxColors.brandGold),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(JovxPartnerSalesStrings.stockWarningTitle, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  for (final w in s.stockWarnings)
                    Text(JovxPartnerSalesStrings.stockWarningLine(w.name, w.requested, w.available), style: JovxTypography.caption),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: JovxColors.evergreen, borderRadius: BorderRadius.circular(JovxRadii.hero)),
            child: Column(
              children: [
                Icon(s.cancelled ? Icons.cancel_rounded : Icons.check_circle_rounded, color: JovxColors.brandGold, size: 40),
                const SizedBox(height: 6),
                Text(
                  s.cancelled
                      ? JovxPartnerSalesStrings.cancelledBadge
                      : widget.justSold
                      ? JovxPartnerSalesStrings.justSold
                      : JovxPartnerSalesStrings.receiptTitle,
                  style: JovxTypography.label.copyWith(color: JovxColors.brandCream),
                ),
                const SizedBox(height: 4),
                Text(
                  _money(s.net),
                  key: const Key('receipt-net'),
                  style: JovxTypography.numericDisplay.copyWith(color: JovxColors.brandCream, fontSize: 34),
                ),
              ],
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
              child: Text(note, key: const Key('receipt-cancel-note')),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            decoration: _card,
            child: Column(
              children: [
                for (final (i, r) in rows.indexed) ...[
                  if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(child: Text(r.$1, style: JovxTypography.body.copyWith(color: JovxColors.gray))),
                        Flexible(
                          child: Text(r.$2, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700, color: JovxColors.evergreen)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (s.lines.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              decoration: _card,
              child: Column(
                children: [
                  for (final (i, l) in s.lines.indexed) ...[
                    if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(child: Text(jovxQuantityText(l.name, JovxCurrency.format(l.quantity)))),
                          Text(_money(l.net), style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_canCancel)
            OutlinedButton(
              key: const Key('receipt-cancel'),
              onPressed: _busy ? null : _requestCancel,
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), foregroundColor: JovxColors.error),
              child: Text(_busy ? JovxPartnerSalesStrings.saving : JovxPartnerSalesStrings.requestCancel),
            ),
        ],
      ),
      bottomNavigationBar: _next(context),
    );
  }
}
