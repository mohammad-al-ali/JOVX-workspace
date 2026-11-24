import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/core/design/jovx_motion.dart';
import 'package:jovx_flutter_clean/core/design/jovx_radius.dart';
import 'package:jovx_flutter_clean/core/design/jovx_shadows.dart';
import 'package:jovx_flutter_clean/core/design/jovx_spacing.dart';

void main() {
  test('color roles keep the V3 values after the token consolidation', () {
    expect(JovxColors.evergreen, const Color(0xFF0F3D32));
    expect(JovxColors.emerald, const Color(0xFF16C47F));
    expect(JovxColors.warmAccent, const Color(0xFFE4A93A));
    expect(JovxColors.warmSoft, const Color(0xFFF8EED8));
    expect(JovxColors.softWhite, const Color(0xFFFAF7F0));
    expect(JovxColors.lightGray, const Color(0xFFE6ECE9));
    expect(JovxColors.gray, const Color(0xFF6B7470));
    expect(JovxColors.mintSoft, const Color(0xFFEAF8F3));
    expect(JovxColors.error, const Color(0xFFB42318));
    expect(JovxColors.white, const Color(0xFFFFFFFF));
  });

  test('radius, spacing and motion keep their former values', () {
    expect(
      [
        JovxRadii.sm,
        JovxRadii.md,
        JovxRadii.lg,
        JovxRadii.hero,
        JovxRadii.pill,
      ],
      [12.0, 16.0, 20.0, 24.0, 999.0],
    );
    expect(
      [JovxSpacing.sm, JovxSpacing.md, JovxSpacing.lg],
      [12.0, 16.0, 24.0],
    );
    expect(JovxMotionSpec.fast, const Duration(milliseconds: 150));
    expect(JovxMotionSpec.normal, const Duration(milliseconds: 250));
  });

  test('lift shadows keep the exact former elevation values', () {
    expect(JovxShadows.premiumLift.single.color, const Color(0x160D1110));
    expect(JovxShadows.premiumLift.single.blurRadius, 28);
    expect(JovxShadows.premiumLift.single.offset, const Offset(0, 12));
    expect(JovxShadows.softLift.single.color, const Color(0x0A0D1110));
    expect(JovxShadows.softLift.single.blurRadius, 16);
    expect(JovxShadows.softLift.single.offset, const Offset(0, 7));
  });
}
