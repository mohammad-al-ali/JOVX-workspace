import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/partner_home_repository.dart';
import 'partner_home_controller.dart';
import 'partner_stats_controller.dart';

String _failureText(PartnerHomeFailure failure) => switch (failure) {
  PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
  PartnerHomeFailure.forbidden => JovxPartnerHomeStrings.forbidden,
  PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
  PartnerHomeFailure.other => JovxPartnerHomeStrings.loadFailed,
};

String _money(int v) => '${JovxCurrency.format(v)} ${JovxPartnerHomeStrings.currencyUnit}';

/// Damascus is UTC+3 all year; the server's "today" is Damascus too.
String _time(DateTime? at) {
  if (at == null) return '';
  final d = at.toUtc().add(const Duration(hours: 3));
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// The statistics tab: the period's figures, then every sale with its details.
class PartnerStatsScreen extends StatelessWidget {
  const PartnerStatsScreen({super.key, required this.controller, this.showBack = false});

  /// True when the screen is opened from the account page instead of being a tab.
  final bool showBack;

  final PartnerStatsController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: JovxMemberBar(title: JovxPartnerHomeStrings.statsTitle, showBack: showBack),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) => RefreshIndicator(
        onRefresh: controller.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Periods(selected: controller.days, onSelected: controller.selectDays),
            const SizedBox(height: 12),
            _Figures(controller: controller),
            const SizedBox(height: 22),
            Text(
              JovxPartnerHomeStrings.salesListTitle,
              style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 20),
            ),
            const SizedBox(height: 10),
            _SalesList(controller: controller),
          ],
        ),
      ),
    ),
  );
}

class _Periods extends StatelessWidget {
  const _Periods({required this.selected, required this.onSelected});
  final int selected;
  final ValueChanged<int> onSelected;

  static const _labels = {1: JovxPartnerHomeStrings.today, 7: JovxPartnerHomeStrings.sevenDays, 30: JovxPartnerHomeStrings.thirtyDays};

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: JovxColors.softGray, borderRadius: BorderRadius.circular(JovxRadii.pill)),
    child: Row(
      children: [
        for (final e in _labels.entries)
          Expanded(
            child: GestureDetector(
              key: ValueKey('partner-stats-period-${e.key}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 9),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected == e.key ? JovxColors.evergreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(JovxRadii.pill),
                ),
                child: Text(
                  e.value,
                  style: JovxTypography.label.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected == e.key ? Colors.white : JovxColors.gray,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Figures extends StatelessWidget {
  const _Figures({required this.controller});
  final PartnerStatsController controller;

  @override
  Widget build(BuildContext context) {
    final section = controller.summary;
    final s = section.value;
    if (s == null) {
      return section.failed
          ? JovxErrorState(message: _failureText(section.failure!), onRetry: controller.loadSummary)
          : const JovxSkeletonBar(height: 150, radius: 18);
    }
    final rows = [
      (JovxPartnerHomeStrings.salesCount, JovxCurrency.format(s.sales)),
      (JovxPartnerHomeStrings.customers, JovxCurrency.format(s.customers)),
      (JovxPartnerHomeStrings.gross, _money(s.gross)),
      (JovxPartnerHomeStrings.discount, _money(s.discount)),
      (JovxPartnerHomeStrings.net, _money(s.net)),
      (JovxPartnerHomeStrings.points, JovxCurrency.format(s.points)),
    ];
    return Opacity(
      opacity: section.loading ? .55 : 1,
      child: _Panel(
        child: Column(
          children: [
            for (final (i, r) in rows.indexed) ...[
              if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
              _KeyValue(r.$1, r.$2, strong: i == 4),
            ],
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: JovxColors.lightGray),
      boxShadow: JovxShadows.soft,
    ),
    child: child,
  );
}

class _KeyValue extends StatelessWidget {
  const _KeyValue(this.label, this.value, {this.strong = false});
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

class _SalesList extends StatelessWidget {
  const _SalesList({required this.controller});
  final PartnerStatsController controller;

  @override
  Widget build(BuildContext context) {
    final section = controller.sales;
    final sales = section.value;
    if (sales == null) {
      return section.failed
          ? JovxErrorState(message: _failureText(section.failure!), onRetry: controller.loadSales)
          : const JovxSkeletonBar(height: 140, radius: 18);
    }
    if (sales.isEmpty) {
      return const JovxEmptyState(icon: Icons.receipt_long_outlined, title: JovxPartnerHomeStrings.recentEmpty);
    }
    return Column(
      children: [
        _Panel(
          child: Column(
            children: [
              for (final (i, sale) in sales.indexed) ...[
                if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
                _SaleRow(sale: sale),
              ],
            ],
          ),
        ),
        if (section.failed)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: JovxErrorState(message: _failureText(section.failure!), onRetry: controller.loadMore),
          )
        else if (controller.hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: controller.loadingMore
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5))
                : TextButton(
                    key: const Key('partner-stats-more'),
                    onPressed: controller.loadMore,
                    child: const Text(JovxPartnerHomeStrings.loadMore),
                  ),
          ),
      ],
    );
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.sale});
  final PartnerSaleItem sale;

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
                Text(_time(sale.createdAt), style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _money(sale.net),
                style: JovxTypography.label.copyWith(
                  color: sale.cancelled ? JovxColors.gray : JovxColors.evergreen,
                  fontWeight: FontWeight.w700,
                  decoration: sale.cancelled ? TextDecoration.lineThrough : null,
                ),
              ),
              if (sale.cancelled)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: JovxStatusPill(label: JovxPartnerHomeStrings.cancelled, kind: JovxStatusKind.danger, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_left_rounded, color: JovxColors.gray),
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
    builder: (_) => Directionality(textDirection: TextDirection.rtl, child: _SaleDetails(sale: sale)),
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
      (JovxPartnerHomeStrings.gross, _money(sale.gross)),
      (
        JovxPartnerHomeStrings.discount,
        sale.discountPercent == null
            ? _money(sale.discount)
            : '${_money(sale.discount)} (${JovxPartnerHomeStrings.discountPercent(sale.discountPercent!.toStringAsFixed(sale.discountPercent! % 1 == 0 ? 0 : 1))})',
      ),
      (JovxPartnerHomeStrings.net, _money(sale.net)),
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
            for (final r in rows) _KeyValue(r.$1, r.$2),
            const SizedBox(height: 10),
            Text(JovxPartnerHomeStrings.items, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700, color: JovxColors.evergreen)),
            const SizedBox(height: 6),
            if (sale.lines.isEmpty)
              Text(JovxPartnerHomeStrings.noLines, style: JovxTypography.body.copyWith(color: JovxColors.gray))
            else
              _Panel(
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
                            Text(_money(l.net), style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700)),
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
              child: const Text(JovxPartnerHomeStrings.close),
            ),
          ],
        ),
      ),
    );
  }
}
