import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/points_report.dart';
import 'points_report_strings.dart';

/// What the partners bought, gave to members and got back in a period.
class PointsPeriodTab extends StatelessWidget {
  const PointsPeriodTab({super.key, required this.period, required this.onChangePeriod});

  final PointsPeriod period;
  final VoidCallback onChangePeriod;

  Widget _fact(String label, int value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AdminSpace.xxs),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(PointsReportStrings.number(value), style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final moved = period.partners.where((p) => p.moved).toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AdminSpace.md),
      children: [
        OutlinedButton.icon(
          key: const Key('points-period'),
          onPressed: onChangePeriod,
          icon: const Icon(Icons.date_range_outlined),
          label: Text(
            '${PointsReportStrings.date(period.from)} – ${PointsReportStrings.date(period.to)}',
            textDirection: TextDirection.ltr,
          ),
        ),
        const SizedBox(height: AdminSpace.sm),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AdminSpace.md),
            child: Column(
              children: [
                _fact(PointsReportStrings.bought, period.bought),
                _fact(PointsReportStrings.granted, period.granted),
                _fact(PointsReportStrings.refunded, period.refunded),
              ],
            ),
          ),
        ),
        const SizedBox(height: AdminSpace.sm),
        if (moved.isEmpty)
          const EmptyState(PointsReportStrings.noMovement)
        else
          for (final partner in moved)
            Card(
              child: ListTile(
                key: Key('points-movement-${partner.partnerId}'),
                title: Text(partner.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [
                    '${PointsReportStrings.boughtShort} ${PointsReportStrings.number(partner.bought)}',
                    '${PointsReportStrings.grantedShort} ${PointsReportStrings.number(partner.granted)}',
                    '${PointsReportStrings.refundedShort} ${PointsReportStrings.number(partner.refunded)}',
                  ].join(' · '),
                ),
              ),
            ),
      ],
    );
  }
}
