import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_filter.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../domain/partner_home_repository.dart';
import 'partner_home_failure.dart';
import 'partner_sale_list.dart';
import 'partner_stats_controller.dart';
import 'partner_stats_figures.dart';

/// The partner's sales dashboard: a period that drives the whole page, its figures,
/// then its sales day by day, the next page read as the partner scrolls down.
class PartnerStatsScreen extends StatelessWidget {
  const PartnerStatsScreen({super.key, required this.controller, required this.onOpenSale, this.showBack = false, this.now});

  /// True when the screen is opened from the account page instead of being a tab.
  final bool showBack;

  final PartnerStatsController controller;
  final ValueChanged<PartnerSaleItem> onOpenSale;

  /// The clock behind "today" and "yesterday"; tests fix it.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: JovxMemberBar(title: JovxPartnerHomeStrings.statsTitle, showBack: showBack),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) => PartnerLoadOnScroll(
        sales: controller,
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: CustomScrollView(
            key: const Key('partner-stats'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Periods(selected: controller.days, onSelected: controller.selectDays),
                      const SizedBox(height: 12),
                      PartnerStatsFigures(controller: controller),
                      const SizedBox(height: 22),
                      _StatusFilter(selected: controller.status, onSelected: controller.selectStatus),
                    ],
                  ),
                ),
              ),
              ..._salesSlivers(),
              SliverToBoxAdapter(child: PartnerSalesFooter(sales: controller)),
            ],
          ),
        ),
      ),
    ),
  );

  /// One white card per Damascus day, under that day's name.
  List<Widget> _salesSlivers() {
    Widget boxed(Widget child) => SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      sliver: SliverToBoxAdapter(child: child),
    );
    final section = controller.sales;
    final sales = section.value;
    if (sales == null || (sales.isEmpty && section.failed)) {
      return [
        boxed(
          section.failed
              ? JovxErrorState(message: partnerFailureText(section.failure!), onRetry: controller.loadSales)
              : const JovxSkeletonBar(height: 140, radius: 18),
        ),
      ];
    }
    if (sales.isEmpty) {
      return [
        boxed(
          JovxEmptyState(
            icon: Icons.receipt_long_outlined,
            title: controller.status == null ? JovxPartnerHomeStrings.recentEmpty : JovxPartnerHomeStrings.noMatch,
          ),
        ),
      ];
    }
    final groups = <String, List<PartnerSaleItem>>{};
    final today = partnerDay((now ?? DateTime.now)());
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    for (final sale in sales) {
      final at = sale.createdAt;
      final day = at == null ? null : partnerDay(at);
      final label = day == null
          ? ''
          : day == today
          ? JovxPartnerHomeStrings.today
          : day == yesterday
          ? JovxPartnerHomeStrings.yesterday
          : partnerShortDay(day);
      (groups[label] ??= []).add(sale);
    }
    return [
      for (final MapEntry(key: label, value: items) in groups.entries) ...[
        boxed(Text(label, style: JovxTypography.caption.copyWith(color: JovxColors.gray, fontSize: 13))),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          sliver: DecoratedSliver(
            decoration: partnerPanelDecoration(),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 1, color: JovxColors.lightGray),
              itemBuilder: (_, i) => Material(
                type: MaterialType.transparency,
                child: PartnerSaleRow(sale: items[i], onOpen: onOpenSale, timeOnly: true),
              ),
            ),
          ),
        ),
      ],
    ];
  }
}

class _Periods extends StatelessWidget {
  const _Periods({required this.selected, required this.onSelected});
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: JovxColors.softGray, borderRadius: BorderRadius.circular(JovxRadii.pill)),
    child: Row(
      children: [
        for (final e in partnerPeriodLabels.entries)
          Expanded(
            child: Semantics(
              button: true,
              selected: selected == e.key,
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
          ),
      ],
    ),
  );
}

/// The title of the sales list with its filter button.
class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.selected, required this.onSelected});
  final PartnerSaleStatus? selected;
  final ValueChanged<PartnerSaleStatus?> onSelected;

  String _label(PartnerSaleStatus? status) => switch (status) {
    null => JovxPartnerHomeStrings.filterAll,
    PartnerSaleStatus.completed => JovxPartnerHomeStrings.statusDone,
    PartnerSaleStatus.cancelled => JovxPartnerHomeStrings.cancelled,
  };

  Future<void> _choose(BuildContext context) async {
    final chosen = await showJovxFilterSheet<PartnerSaleStatus?>(
      context,
      title: JovxPartnerHomeStrings.salesFilterTitle,
      current: selected,
      options: [
        for (final status in [null, ...PartnerSaleStatus.values])
          (
            value: status,
            label: _label(status),
            key: ValueKey('partner-stats-status-${status?.name ?? 'all'}'),
          ),
      ],
    );
    if (chosen != null) onSelected(chosen.value);
  }

  @override
  Widget build(BuildContext context) => JovxFilterLine(
    leading: Text(
      JovxPartnerHomeStrings.salesListTitle,
      style: partnerSectionTitle(),
    ),
    chosen: selected == null ? null : _label(selected),
    onClear: () => onSelected(null),
    button: JovxFilterButton(
      key: const Key('partner-stats-filter'),
      tooltip: JovxPartnerHomeStrings.salesFilterTitle,
      count: selected == null ? 0 : 1,
      onTap: () => _choose(context),
    ),
  );
}
