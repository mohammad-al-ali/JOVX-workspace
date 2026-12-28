import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../domain/partner_home_repository.dart';
import 'partner_home_failure.dart';
import 'partner_sale_list.dart';
import 'partner_stats_controller.dart';

Map<int, String> get partnerPeriodLabels => {
  1: JovxPartnerHomeStrings.today,
  7: JovxPartnerHomeStrings.sevenDays,
  30: JovxPartnerHomeStrings.thirtyDays,
};

TextStyle partnerSectionTitle() => JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 18);

/// The top of the dashboard: what the period collected, the counts beside it, the
/// sales day by day and the best sellers.
class PartnerStatsFigures extends StatelessWidget {
  const PartnerStatsFigures({super.key, required this.controller});
  final PartnerStatsController controller;

  @override
  Widget build(BuildContext context) {
    final section = controller.summary;
    final s = section.value;
    if (s == null) {
      return section.failed
          ? JovxErrorState(message: partnerFailureText(section.failure!), onRetry: controller.loadSummary)
          : const JovxSkeletonBar(height: 260, radius: 18);
    }
    return Opacity(
      opacity: section.loading ? .55 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Collected(summary: s),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Tile(JovxCurrency.format(s.sales), JovxPartnerHomeStrings.salesUnit)),
              const SizedBox(width: 10),
              Expanded(child: _Tile(JovxCurrency.format(s.customers), JovxPartnerHomeStrings.customersUnit)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Tile(JovxCurrency.format(s.points), JovxPartnerHomeStrings.pointsGiven)),
              const SizedBox(width: 10),
              Expanded(child: _Tile(partnerMoney(s.discount), JovxPartnerHomeStrings.membersSaved)),
            ],
          ),
          // One day is already the figure above; a chart of it would say nothing.
          if (s.daily.length > 1) ...[
            const SizedBox(height: 22),
            Text(JovxPartnerHomeStrings.dailyTitle, style: partnerSectionTitle()),
            const SizedBox(height: 10),
            _DailyChart(key: ValueKey(s.days), daily: s.daily),
          ],
          if (s.topProducts.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(JovxPartnerHomeStrings.topProductsTitle, style: partnerSectionTitle()),
            const SizedBox(height: 10),
            _TopProducts(products: s.topProducts),
          ],
        ],
      ),
    );
  }
}

class _Collected extends StatelessWidget {
  const _Collected({required this.summary});
  final PartnerSalesSummary summary;

  @override
  Widget build(BuildContext context) {
    final soft = JovxTypography.body.copyWith(color: JovxColors.brandCream.withValues(alpha: .85), fontSize: 13);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: JovxColors.evergreen, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(JovxPartnerHomeStrings.netOf(partnerPeriodLabels[summary.days] ?? ''), style: soft),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              partnerMoney(summary.net),
              key: const Key('partner-stats-net'),
              style: JovxTypography.numericDisplay.copyWith(color: JovxColors.brandCream, fontSize: 32),
            ),
          ),
          const SizedBox(height: 4),
          Text(JovxPartnerHomeStrings.beforeDiscount(partnerMoney(summary.gross)), style: soft),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => PartnerPanel(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: JovxTypography.numericDisplay.copyWith(color: JovxColors.evergreen, fontSize: 20)),
          ),
          Text(label, style: JovxTypography.caption.copyWith(color: JovxColors.gray, fontSize: 12)),
        ],
      ),
    ),
  );
}

/// One bar per day; a tap reads that day's figures out above the bars.
class _DailyChart extends StatefulWidget {
  const _DailyChart({super.key, required this.daily});
  final List<PartnerDailySales> daily;

  @override
  State<_DailyChart> createState() => _DailyChartState();
}

class _DailyChartState extends State<_DailyChart> {
  static const _height = 96.0;

  /// Null follows the latest day.
  int? _picked;

  String _figures(PartnerDailySales d) => JovxPartnerHomeStrings.dayFigures(
    partnerShortDay(d.day),
    partnerMoney(d.net),
    JovxCurrency.format(d.sales),
  );

  @override
  Widget build(BuildContext context) {
    final days = widget.daily;
    final picked = min(_picked ?? days.length - 1, days.length - 1);
    final highest = days.fold<int>(0, (top, d) => max(top, d.net));
    final caption = JovxTypography.caption.copyWith(color: JovxColors.gray, fontSize: 12);
    return PartnerPanel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _figures(days[picked]),
              key: const Key('partner-stats-day'),
              style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final (i, d) in days.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == picked,
                      label: _figures(d),
                      child: GestureDetector(
                        key: ValueKey('partner-stats-bar-$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _picked = i),
                        child: Container(
                          height: _height,
                          alignment: Alignment.bottomCenter,
                          padding: EdgeInsets.symmetric(horizontal: days.length > 10 ? 1 : 4),
                          child: Container(
                            // A silent day keeps a sliver so the axis stays readable.
                            height: highest == 0 ? 3.0 : max(3.0, _height * d.net / highest),
                            decoration: BoxDecoration(
                              color: i == picked ? JovxColors.evergreen : JovxColors.emerald.withValues(alpha: .35),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(partnerShortDay(days.first.day), style: caption),
                Text(partnerShortDay(days.last.day), style: caption),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TopProducts extends StatelessWidget {
  const _TopProducts({required this.products});
  final List<PartnerTopProduct> products;

  @override
  Widget build(BuildContext context) => PartnerPanel(
    child: Column(
      children: [
        for (final (i, p) in products.indexed) ...[
          if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: i == 0 ? JovxColors.brandGold : JovxColors.mintSoft, shape: BoxShape.circle),
                  child: Text(
                    JovxCurrency.format(i + 1),
                    style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                      Text(
                        JovxPartnerHomeStrings.pieces(JovxCurrency.format(p.quantity)),
                        style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                      ),
                    ],
                  ),
                ),
                Text(partnerMoney(p.net), style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
