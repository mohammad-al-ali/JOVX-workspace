import 'package:flutter/material.dart';

import '../../../../core/utils/jovx_currency.dart';
import '../../../../core/widgets/jovx_brand_panel.dart';
import '../../../../core/widgets/jovx_brand_stats.dart';
import '../../domain/savings_models.dart';
import '../../../../core/localization/jovx_l10n.dart';

/// The green head of the savings page, in the Home card's style (owner
/// decisions 2026-12-08 and 2026-12-13: edge to edge, the page's member bar
/// pinned over it): the total and one band of figures. A family
/// account sees only his own savings: no household total (owner decision
/// 2026-12-20).
class SavingsHero extends StatelessWidget {
  final SavingsSnapshot data;
  final int daysRemaining;
  const SavingsHero({
    super.key,
    required this.data,
    required this.daysRemaining,
  });

  @override
  Widget build(BuildContext context) => JovxBrandTopPanel(
    key: const Key('savings-hero'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JovxBrandLabel(
          data.isFamily
              ? jovxL10n.savingsMineOnly
              : data.walletShared
              ? jovxL10n.savingsFamilyTotal
              : jovxL10n.savingsMyTotal,
        ),
        const SizedBox(height: 2),
        JovxBrandAmount(
          key: const Key('savings-total'),
          value: JovxCurrency.formatSyp(
            data.isFamily ? data.personalSavings : data.totalSavings,
          ),
        ),
        const SizedBox(height: 14),
        JovxBrandStatStrip(
          stats: [
            JovxBrandStat(
              icon: Icons.verified_outlined,
              value: JovxCurrency.formatNumber(data.summary.confirmedCount),
              label: jovxL10n.savingsOperations,
            ),
            JovxBrandStat(
              icon: Icons.receipt_long_outlined,
              value: JovxCurrency.formatSyp(data.summary.grossTotalSyp),
              label: jovxL10n.savingsBeforeDiscount,
              ltrValue: true,
            ),
            JovxBrandStat(
              icon: Icons.calendar_month_outlined,
              value: JovxCurrency.formatNumber(
                daysRemaining < 0 ? 0 : daysRemaining,
              ),
              label: jovxL10n.commonDayLeft,
            ),
          ],
        ),
      ],
    ),
  );
}
