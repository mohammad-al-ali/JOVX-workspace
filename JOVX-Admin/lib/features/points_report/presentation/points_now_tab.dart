import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/points_report.dart';
import 'points_report_strings.dart';

/// Every point of the system now: the total, its active and frozen
/// parts, and who holds it. The filters only choose what is shown.
class PointsNowTab extends StatefulWidget {
  const PointsNowTab({super.key, required this.overview, required this.onOpenPartner});

  final PointsOverview overview;
  final ValueChanged<PointsHolder> onOpenPartner;

  @override
  State<PointsNowTab> createState() => _PointsNowTabState();
}

class _PointsNowTabState extends State<PointsNowTab> {
  PointsBucket? bucket;
  PointsHolderKind? kind;

  Widget _total() {
    final overview = widget.overview;
    return Container(
      key: const Key('points-total'),
      padding: const EdgeInsets.all(AdminSpace.lg),
      decoration: BoxDecoration(
        color: AdminPalette.forest,
        borderRadius: BorderRadius.circular(AdminRadius.large),
      ),
      child: Column(
        children: [
          const Text(PointsReportStrings.total, style: TextStyle(color: Colors.white70)),
          Text(
            PointsReportStrings.number(overview.all.total),
            style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800),
          ),
          const Text(PointsReportStrings.points, style: TextStyle(color: Colors.white70)),
          const SizedBox(height: AdminSpace.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final side in [
                (PointsReportStrings.partnersSide, overview.partners.total),
                (PointsReportStrings.membersSide, overview.members.total),
              ])
                Text(
                  '${side.$1}: ${PointsReportStrings.number(side.$2)}',
                  style: const TextStyle(color: Colors.white),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bucketCard(PointsBucket value) {
    final selected = bucket == value;
    return Expanded(
      child: Card(
        color: selected ? AdminPalette.greenSoft : AdminPalette.surface,
        child: InkWell(
          key: Key('points-bucket-${value.name}'),
          borderRadius: BorderRadius.circular(AdminRadius.medium),
          // A second tap goes back to everything.
          onTap: () => setState(() => bucket = selected ? null : value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AdminSpace.sm, horizontal: AdminSpace.xxs),
            child: Column(
              children: [
                Text(PointsReportStrings.bucket(value), style: const TextStyle(color: AdminPalette.muted)),
                FittedBox(
                  child: Text(
                    PointsReportStrings.number(widget.overview.all.of(value)),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _holder(PointsHolder holder) {
    final partner = holder.kind == PointsHolderKind.partner;
    final parts = [
      for (final value in PointsBucket.values)
        if (holder.points.of(value) > 0)
          '${PointsReportStrings.bucket(value)} ${PointsReportStrings.number(holder.points.of(value))}',
    ];
    return Card(
      child: ListTile(
        key: Key('points-holder-${holder.id}'),
        onTap: partner ? () => widget.onOpenPartner(holder) : null,
        leading: Icon(partner ? Icons.storefront_outlined : Icons.person_outline, color: AdminPalette.forest),
        title: Text(holder.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [
            [
              partner ? PointsReportStrings.partner : PointsReportStrings.member,
              ?holder.memberNumber,
              if (holder.state != PointsHolderState.active) PointsReportStrings.state(holder.state),
            ].join(' · '),
            parts.join(' · '),
          ].join('\n'),
        ),
        trailing: Text(
          PointsReportStrings.number(holder.points.of(bucket)),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final holder in widget.overview.holders)
        if ((kind == null || holder.kind == kind) && holder.points.of(bucket) > 0) holder,
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AdminSpace.md),
      children: [
        _total(),
        const SizedBox(height: AdminSpace.sm),
        Row(children: [for (final value in PointsBucket.values) _bucketCard(value)]),
        if (bucket case final selected?)
          Padding(
            padding: const EdgeInsets.all(AdminSpace.xxs),
            child: Text(
              PointsReportStrings.bucketNote(selected),
              style: const TextStyle(color: AdminPalette.muted),
            ),
          ),
        const SizedBox(height: AdminSpace.sm),
        Text(PointsReportStrings.holders, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AdminSpace.xs),
        Wrap(
          spacing: AdminSpace.xs,
          children: [
            for (final option in [
              (null, PointsReportStrings.all),
              (PointsHolderKind.partner, PointsReportStrings.partners),
              (PointsHolderKind.member, PointsReportStrings.members),
            ])
              ChoiceChip(
                key: Key('points-kind-${option.$1?.name ?? 'all'}'),
                label: Text(option.$2),
                selected: kind == option.$1,
                onSelected: (_) => setState(() => kind = option.$1),
              ),
          ],
        ),
        const SizedBox(height: AdminSpace.xs),
        if (shown.isEmpty)
          const EmptyState(PointsReportStrings.empty)
        else
          for (final holder in shown) _holder(holder),
      ],
    );
  }
}
