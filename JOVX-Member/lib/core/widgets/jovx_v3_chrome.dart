import 'package:flutter/material.dart';

import '../brand/jovx_mark.dart';
import '../design/jovx_colors.dart';
import '../design/jovx_typography.dart';
import 'jovx_min_tap_target.dart';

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

/// A round header button that sits on a light page. Its dark twin is the
/// account button on the green home panel.
class JovxV3CircleAction extends StatelessWidget {
  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  const JovxV3CircleAction({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  /// Same fill and ring the bell uses on a light page.
  static const fill = JovxColors.mintSoft;
  static const ring = JovxColors.lightGray;

  @override
  Widget build(BuildContext context) {
    // The circle stays 40; the touch area is 48. The tap target is outside the
    // tooltip: its own hit test would otherwise stop at the 40 box.
    return JovxMinTapTarget(
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: fill,
          shape: const CircleBorder(side: BorderSide(color: ring)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: IconTheme(
                  data: const IconThemeData(
                    color: JovxColors.evergreen,
                    size: 23,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
