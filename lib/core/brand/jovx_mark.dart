import 'package:flutter/material.dart';
import '../design/jovx_colors.dart';
import '../design/jovx_typography.dart';

class JovxMark extends StatelessWidget {
  final double size;
  final bool monochrome;
  final Color? monochromeColor;

  const JovxMark({
    super.key,
    this.size = 28,
    this.monochrome = false,
    this.monochromeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      monochrome
          ? 'assets/branding/notification_mark.png'
          : 'assets/branding/app_icon.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: monochrome ? (monochromeColor ?? JovxColors.evergreen) : null,
      semanticLabel: 'JOVX',
      filterQuality: FilterQuality.high,
    );
  }
}

class JovxWordmark extends StatelessWidget {
  final Color color;
  final double symbolSize;
  final bool showSymbol;

  const JovxWordmark({
    super.key,
    this.color = JovxColors.evergreen,
    this.symbolSize = 24,
    this.showSymbol = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      textDirection: TextDirection.ltr,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showSymbol) ...[
          JovxMark(size: symbolSize, monochrome: true, monochromeColor: color),
          const SizedBox(width: 8),
        ],
        Text(
          'JOVX',
          style: JovxTypography.h3.copyWith(
            color: color,
            height: 1,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
