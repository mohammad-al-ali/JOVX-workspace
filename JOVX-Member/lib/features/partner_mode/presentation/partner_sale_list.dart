import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/partner_home_repository.dart';
import 'partner_home_failure.dart';
import 'partner_sales_paging.dart';

String partnerMoney(int v) => '${JovxCurrency.format(v)} ${JovxPartnerHomeStrings.currencyUnit}';

/// The Damascus calendar day of [at] (UTC+3 all year; the server's "today" is Damascus too).
DateTime partnerDay(DateTime at) {
  final d = at.toUtc().add(const Duration(hours: 3));
  return DateTime(d.year, d.month, d.day);
}

String _two(int v) => v.toString().padLeft(2, '0');

String partnerShortDay(DateTime day) => '${_two(day.day)}/${_two(day.month)}';

String _clock(DateTime at) {
  final d = at.toUtc().add(const Duration(hours: 3));
  return '${_two(d.hour)}:${_two(d.minute)}';
}

String _time(DateTime? at) => at == null ? '' : '${partnerShortDay(partnerDay(at))}/${partnerDay(at).year} ${_clock(at)}';

/// The white card look shared by the partner's lists and figures.
BoxDecoration partnerPanelDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: JovxColors.lightGray),
  boxShadow: JovxShadows.soft,
);

class PartnerPanel extends StatelessWidget {
  const PartnerPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(decoration: partnerPanelDecoration(), child: child);
}

class PartnerKeyValue extends StatelessWidget {
  const PartnerKeyValue(this.label, this.value, {super.key, this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        Expanded(child: Text(label, style: JovxTypography.body.copyWith(color: JovxColors.gray, fontSize: 14))),
        Flexible(
          child: Text(
            value,
            style: JovxTypography.label.copyWith(
              color: JovxColors.evergreen,
              fontWeight: FontWeight.w700,
              fontSize: strong ? 17 : 15,
            ),
          ),
        ),
      ],
    ),
  );
}

/// One sale in a list; a tap opens its details.
class PartnerSaleRow extends StatelessWidget {
  const PartnerSaleRow({super.key, required this.sale, this.timeOnly = false});
  final PartnerSaleItem sale;

  /// Under a day heading the date is already said.
  final bool timeOnly;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => _showDetails(context, sale),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sale.memberName, maxLines: 1, overflow: TextOverflow.ellipsis, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(timeOnly && sale.createdAt != null ? _clock(sale.createdAt!) : _time(sale.createdAt), style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                partnerMoney(sale.net),
                style: JovxTypography.label.copyWith(
                  color: sale.cancelled ? JovxColors.gray : JovxColors.evergreen,
                  fontWeight: FontWeight.w700,
                  decoration: sale.cancelled ? TextDecoration.lineThrough : null,
                ),
              ),
              if (sale.cancelled)
                Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: JovxStatusPill(label: JovxPartnerHomeStrings.cancelled, kind: JovxStatusKind.danger, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, color: JovxColors.gray),
        ],
      ),
    ),
  );
}

void _showDetails(BuildContext context, PartnerSaleItem sale) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => Directionality(textDirection: jovxTextDirection, child: _SaleDetails(sale: sale)),
  );
}

class _SaleDetails extends StatelessWidget {
  const _SaleDetails({required this.sale});
  final PartnerSaleItem sale;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      (JovxPartnerHomeStrings.member, sale.memberName),
      if (sale.memberNumber.isNotEmpty) (JovxPartnerHomeStrings.memberNumber, sale.memberNumber),
      if (sale.storeName.isNotEmpty) (JovxPartnerHomeStrings.store, sale.storeName),
      if (sale.sellerName.isNotEmpty) (JovxPartnerHomeStrings.seller, sale.sellerName),
      (JovxPartnerHomeStrings.date, _time(sale.createdAt)),
      (JovxPartnerHomeStrings.gross, partnerMoney(sale.gross)),
      (
        JovxPartnerHomeStrings.discount,
        sale.discountPercent == null
            ? partnerMoney(sale.discount)
            : '${partnerMoney(sale.discount)} (${JovxPartnerHomeStrings.discountPercent(sale.discountPercent!.toStringAsFixed(sale.discountPercent! % 1 == 0 ? 0 : 1))})',
      ),
      (JovxPartnerHomeStrings.net, partnerMoney(sale.net)),
      (JovxPartnerHomeStrings.points, JovxCurrency.format(sale.points)),
      (JovxPartnerHomeStrings.status, sale.cancelled ? JovxPartnerHomeStrings.cancelled : JovxPartnerHomeStrings.statusDone),
    ];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: JovxColors.lightGray, borderRadius: BorderRadius.circular(4))),
            ),
            const SizedBox(height: 14),
            Text(JovxPartnerHomeStrings.saleDetails, style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 20)),
            const SizedBox(height: 10),
            for (final r in rows) PartnerKeyValue(r.$1, r.$2),
            const SizedBox(height: 10),
            Text(JovxPartnerHomeStrings.items, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700, color: JovxColors.evergreen)),
            const SizedBox(height: 6),
            if (sale.lines.isEmpty)
              Text(JovxPartnerHomeStrings.noLines, style: JovxTypography.body.copyWith(color: JovxColors.gray))
            else
              PartnerPanel(
                child: Column(
                  children: [
                    for (final (i, l) in sale.lines.indexed) ...[
                      if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l.name, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                                  Text(
                                    JovxPartnerHomeStrings.pieces(JovxCurrency.format(l.quantity)),
                                    style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                                  ),
                                ],
                              ),
                            ),
                            Text(partnerMoney(l.net), style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: JovxColors.evergreen),
              child: Text(JovxPartnerHomeStrings.close),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the next page as the reader nears the end of the scroll view under it.
class PartnerLoadOnScroll extends StatelessWidget {
  const PartnerLoadOnScroll({super.key, required this.sales, required this.child});
  final PartnerSalesPaging sales;
  final Widget child;

  /// How close to the end the next page is asked for.
  static const double _ahead = 400;

  bool _onMetrics(ScrollMetrics metrics) {
    if (metrics.axis == Axis.vertical && metrics.extentAfter < _ahead) sales.loadMore();
    return false;
  }

  // Metrics changes cover a first page too short to scroll; scroll updates cover the rest.
  @override
  Widget build(BuildContext context) => NotificationListener<ScrollMetricsNotification>(
    onNotification: (n) => _onMetrics(n.metrics),
    child: NotificationListener<ScrollUpdateNotification>(
      onNotification: (n) => _onMetrics(n.metrics),
      child: child,
    ),
  );
}

/// Under the list: the next page on its way, or why it or the reload did not come.
class PartnerSalesFooter extends StatelessWidget {
  const PartnerSalesFooter({super.key, required this.sales});
  final PartnerSalesPaging sales;

  @override
  Widget build(BuildContext context) {
    final section = sales.sales;
    final listed = section.value?.isNotEmpty ?? false;
    final more = sales.moreFailure;
    final Widget? child;
    if (listed && section.failed) {
      child = JovxErrorState(message: partnerFailureText(section.failure!), onRetry: sales.loadSales);
    } else if (more != null) {
      child = JovxErrorState(message: partnerFailureText(more), onRetry: sales.retryMore);
    } else if (sales.loadingMore) {
      child = const Center(child: CircularProgressIndicator(strokeWidth: 2.5));
    } else {
      child = null;
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + MediaQuery.paddingOf(context).bottom),
      child: child,
    );
  }
}
