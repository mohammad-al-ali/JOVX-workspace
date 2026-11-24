import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_radius.dart';

/// Unified visual policy for real-world imagery in JOVX.
///
/// The policy keeps crop, fit and focal alignment explicit so partner/product
/// media can be tuned later without rewriting screen layout.
class JovxMediaPolicy {
  final double aspectRatio;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  const JovxMediaPolicy({
    required this.aspectRatio,
    required this.fit,
    this.alignment = Alignment.center,
  });

  JovxMediaPolicy copyWith({
    double? aspectRatio,
    BoxFit? fit,
    AlignmentGeometry? alignment,
  }) {
    return JovxMediaPolicy(
      aspectRatio: aspectRatio ?? this.aspectRatio,
      fit: fit ?? this.fit,
      alignment: alignment ?? this.alignment,
    );
  }

  static const partnerCover = JovxMediaPolicy(
    aspectRatio: 4 / 3,
    fit: BoxFit.cover,
  );

  static const productGrid = JovxMediaPolicy(
    aspectRatio: 4 / 3,
    fit: BoxFit.cover,
  );

  static const productDetail = JovxMediaPolicy(
    // Keep portrait uploads fully visible without letting the gallery consume
    // an entire phone screen before the product information starts.
    aspectRatio: 4 / 3,
    fit: BoxFit.contain,
  );
}

typedef JovxMediaBuilder = Widget Function(
  BuildContext context,
  BoxFit fit,
  AlignmentGeometry alignment,
);

class JovxMediaFrame extends StatelessWidget {
  final JovxMediaPolicy policy;
  final JovxMediaBuilder builder;
  final BorderRadiusGeometry borderRadius;
  final Color backgroundColor;

  const JovxMediaFrame({
    super.key,
    required this.policy,
    required this.builder,
    this.borderRadius = const BorderRadius.all(Radius.circular(JovxRadii.md)),
    this.backgroundColor = JovxColors.mintSoft,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: policy.aspectRatio,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: ColoredBox(
          color: backgroundColor,
          child: builder(context, policy.fit, policy.alignment),
        ),
      ),
    );
  }
}
