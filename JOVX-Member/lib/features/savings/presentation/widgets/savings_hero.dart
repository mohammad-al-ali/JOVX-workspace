import 'package:flutter/material.dart';

import '../../../../core/utils/jovx_currency.dart';
import '../../../../core/widgets/jovx_brand_panel.dart';
import '../../../../core/widgets/jovx_brand_stats.dart';
import '../../domain/savings_models.dart';

/// The green head of the savings page, in the Home card's style (owner
/// decision 2026-12-08): the total, one band of figures and, for a family
/// account, the household total on a gold bar.
class SavingsHero extends StatelessWidget {
  final SavingsSnapshot data;
  final int daysRemaining;
  const SavingsHero({
    super.key,
    required this.data,
    required this.daysRemaining,
  });

  @override
  Widget build(BuildContext context) => JovxBrandPanel(
    key: const Key('savings-hero'),
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JovxBrandLabel(
          data.isFamily
              ? 'توفيري أنا'
              : data.walletShared
              ? 'إجمالي توفير العائلة'
              : 'إجمالي توفيري',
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
              label: 'عمليات موفرة',
            ),
            JovxBrandStat(
              icon: Icons.receipt_long_outlined,
              value: JovxCurrency.formatSyp(data.summary.grossTotalSyp),
              label: 'قبل الخصم',
              ltrValue: true,
            ),
            JovxBrandStat(
              icon: Icons.calendar_month_outlined,
              value: JovxCurrency.formatNumber(
                daysRemaining < 0 ? 0 : daysRemaining,
              ),
              label: 'يوم متبقٍ',
            ),
          ],
        ),
        if (data.isFamily) ...[
          const SizedBox(height: 12),
          JovxBrandGoldBar(
            key: const Key('savings-family-total'),
            icon: Icons.family_restroom_rounded,
            label: 'توفير العائلة',
            value: '${JovxCurrency.formatSyp(data.familyTotalSavings)} ل.س',
          ),
        ],
      ],
    ),
  );
}
