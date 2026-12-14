import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_brand_panel.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_brand_stats.dart';

/// The brand colours moved into [JovxColors]; their values must not change,
/// and the old top-level names must still resolve to them.
void main() {
  test('the brand tokens keep the values the raw hex had', () {
    expect(JovxColors.brandCream, const Color(0xFFFFF9EE));
    expect(JovxColors.brandGold, const Color(0xFFE8C66B));
    expect(JovxColors.brandForest, const Color(0xFF07543B));
    expect(JovxColors.onBrandGold, const Color(0xFF063E2D));
    expect(JovxColors.brandGreenLight, const Color(0xFF207A59));
    expect(JovxColors.brandGreenDeep, const Color(0xFF092C27));
    expect(JovxColors.brandCreamFill, const Color(0x24FFF9EE));
    expect(JovxColors.brandCreamRing, const Color(0x40FFF9EE));
  });

  test('the old names are aliases of the tokens', () {
    expect(identical(jovxBrandCream, JovxColors.brandCream), isTrue);
    expect(identical(jovxBrandGold, JovxColors.brandGold), isTrue);
    expect(identical(jovxBrandForest, JovxColors.brandForest), isTrue);
    expect(identical(jovxOnBrandGold, JovxColors.onBrandGold), isTrue);
  });

  test('the brand gradient has the same stops as before', () {
    expect(jovxBrandGradient.colors, const [
      Color(0xFF207A59),
      Color(0xFF0F3D32),
      Color(0xFF092C27),
    ]);
    expect(jovxBrandGradient.stops, const [0, .58, 1]);
  });
}
