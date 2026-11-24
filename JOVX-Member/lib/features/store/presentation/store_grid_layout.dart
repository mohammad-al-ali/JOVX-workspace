import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_media_frame.dart';

/// Reserve both the image and every possible price row, including scaled text.
SliverGridDelegateWithFixedCrossAxisCount storeProductGridDelegate(
  BuildContext context,
  double availableWidth,
) {
  final cardWidth = (availableWidth - 12) / 2;
  double line(double size, {double? height, FontWeight? weight}) {
    final painter = TextPainter(
      text: TextSpan(
        text: 'أبج 012345',
        style: DefaultTextStyle.of(context).style.merge(TextStyle(
          fontSize: size,
          height: height,
          fontWeight: weight,
        )),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final result = painter.height;
    painter.dispose();
    return result;
  }

  final detailsHeight = 15 + 3 + 5 + 1 + 8 +
      math.max(14, line(10.5, weight: FontWeight.w600)) +
      2 * line(13.8, height: 1.25, weight: FontWeight.w700) +
      line(10.5) +
      line(16, weight: FontWeight.w700) +
      math.max(13, line(10.5, weight: FontWeight.w700));
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    mainAxisExtent: cardWidth / JovxMediaPolicy.productGrid.aspectRatio +
        detailsHeight.ceilToDouble(),
  );
}
