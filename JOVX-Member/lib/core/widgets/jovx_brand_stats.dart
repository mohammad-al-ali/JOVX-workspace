import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_typography.dart';
import '../localization/jovx_l10n.dart';

/// Thin aliases of the brand tokens in [JovxColors], kept so the feature files
/// that import them do not have to change. New code uses [JovxColors].
const jovxBrandCream = JovxColors.brandCream;
const jovxBrandGold = JovxColors.brandGold;
const jovxBrandForest = JovxColors.brandForest;

/// Text and icons on [jovxBrandGold].
const jovxOnBrandGold = JovxColors.onBrandGold;

/// A small cream label over a green panel ("إجمالي توفيري", "الاسم").
class JovxBrandLabel extends StatelessWidget {
  final String text;
  const JovxBrandLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: JovxTypography.label.copyWith(
      color: jovxBrandCream.withValues(alpha: .78),
      fontSize: 13,
      fontWeight: FontWeight.w400,
    ),
  );
}

/// The large cream amount of a green panel, with its small unit after it.
class JovxBrandAmount extends StatelessWidget {
  final String value;
  final String? _unit;
  String get unit => _unit ?? jovxL10n.commonCurrencySyp;
  final double size;
  const JovxBrandAmount({
    super.key,
    required this.value,
    String? unit,
    this.size = 40,
  }) : _unit = unit;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: JovxTypography.numericDisplay.copyWith(
            color: jovxBrandCream,
            fontSize: size,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (unit.isNotEmpty) ...[
          const SizedBox(width: 6),
          Text(
            unit,
            style: JovxTypography.label.copyWith(
              color: jovxBrandCream.withValues(alpha: .85),
              fontSize: 15,
            ),
          ),
        ],
      ],
    ),
  );
}

/// One figure of a [JovxBrandStatStrip].
class JovxBrandStat {
  final IconData icon;
  final String value;
  final String label;
  final bool ltrValue;
  const JovxBrandStat({
    required this.icon,
    required this.value,
    required this.label,
    this.ltrValue = false,
  });
}

/// Up to four figures side by side in one soft cream band, split by thin
/// lines: gold icon, cream value, muted label.
class JovxBrandStatStrip extends StatelessWidget {
  final List<JovxBrandStat> stats;
  const JovxBrandStatStrip({super.key, required this.stats});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: jovxBrandCream.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(16),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0)
              VerticalDivider(
                width: 1,
                thickness: 1,
                indent: 10,
                endIndent: 10,
                color: jovxBrandCream.withValues(alpha: .14),
              ),
            Expanded(child: _Stat(stats[i])),
          ],
        ],
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  final JovxBrandStat stat;
  const _Stat(this.stat);

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${stat.label}: ${stat.value}',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(stat.icon, color: jovxBrandGold, size: 18),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              stat.value,
              maxLines: 1,
              textDirection: stat.ltrValue ? TextDirection.ltr : null,
              style: JovxTypography.label.copyWith(
                color: jovxBrandCream,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: JovxTypography.caption.copyWith(
              color: jovxBrandCream.withValues(alpha: .78),
              fontSize: 11,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The solid gold bar of a green panel: a forest circle with an icon, a label
/// and a value, like the points bar on Home.
class JovxBrandGoldBar extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  const JovxBrandGoldBar({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: jovxBrandGold,
    borderRadius: BorderRadius.circular(999),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 14, 8),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: jovxBrandForest,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: jovxBrandGold, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: JovxTypography.label.copyWith(
                  color: jovxOnBrandGold,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  textDirection: TextDirection.ltr,
                  style: JovxTypography.label.copyWith(
                    color: jovxOnBrandGold,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: jovxOnBrandGold, size: 20),
            ],
          ],
        ),
      ),
    ),
  );
}
