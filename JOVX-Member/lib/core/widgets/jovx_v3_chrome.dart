import 'package:flutter/material.dart';

import '../brand/jovx_mark.dart';
import '../design/jovx_colors.dart';
import '../design/jovx_typography.dart';

class JovxV3BrandRow extends StatelessWidget {
  final Widget? start;
  final Widget? end;
  final double height;
  final Color wordmarkColor;

  const JovxV3BrandRow({
    super.key,
    this.start,
    this.end,
    this.height = 64,
    this.wordmarkColor = JovxColors.evergreen,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          SizedBox(width: 88, child: Align(alignment: AlignmentDirectional.centerStart, child: start)),
          Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: JovxWordmark(symbolSize: 23, color: wordmarkColor)))),
          SizedBox(width: 88, child: Align(alignment: AlignmentDirectional.centerEnd, child: end)),
        ],
      ),
    );
  }
}

class JovxV3PageIntro extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const JovxV3PageIntro({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 22)),
                const SizedBox(height: 3),
                Text(subtitle, style: JovxTypography.body.copyWith(color: JovxColors.gray, fontSize: 13)),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}
