import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/core/design/jovx_motion.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_screen.dart';

void main() {
  test('premium visual system keeps restrained JOVX identity', () {
    expect(JovxColors.evergreen, const Color(0xFF0F3D32));
    expect(JovxColors.warmAccent, const Color(0xFFE4A93A));
    expect(JovxMotionSpec.fast.inMilliseconds, 150);
    const Type homeType = HomeScreen;
    expect(homeType.toString(), 'HomeScreen');
  });
}
