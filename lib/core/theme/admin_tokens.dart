import 'package:flutter/material.dart';

abstract final class AdminPalette {
  // Match Member's core/design/jovx_colors.dart (Visual Identity V3).
  // Launcher artwork has its own approved colors; these are UI roles only.
  static const forest = Color(0xFF0F3D32);
  static const emerald = Color(0xFF16C47F);
  static const emeraldDeep = forest;
  static const mint = Color(0xFFC9F1E6);
  static const accent = emerald;
  static const gold = Color(0xFFE4A93A);
  static const goldSoft = Color(0xFFF8EED8);

  static const ink = Color(0xFF0D1110);
  static const muted = Color(0xFF6B7470);
  static const canvas = Color(0xFFFAF7F0);
  static const surface = Color(0xFFFFFFFF);
  static const line = Color(0xFFE6ECE9);
  static const greenSoft = Color(0xFFEAF8F3);
  static const softGray = Color(0xFFF1F5F3);
  static const surfaceContainer = Color(0xFFF0F4F2);
  static const charcoal = Color(0xFF1E2426);

  // Shared Member header gradient and readable colors on dark surfaces.
  static const brandHighlight = Color(0xFF207A59);
  static const brandShadow = Color(0xFF092C27);
  static const onBrand = surface;
  static const onBrandMuted = mint;
  static const onBrandWarning = goldSoft;
  static const onBrandDanger = Color(0xFFFFC7C2);
  static const dangerSoft = Color(0xFFFFF1F0);

  // Neutral media masks preserve image/camera contrast without brand tinting.
  static const mediaBlack = Color(0xFF000000);
  static const mediaShade = Color(0x99000000);
  static const mediaFadeStart = Color(0x12000000);
  static const mediaFadeEnd = Color(0x88000000);
  static const heroShadow = Color(0x160D1110);

  static const success = Color(0xFF12865C);
  static const warning = Color(0xFFB77916);
  static const danger = Color(0xFFB42318);
  static const info = Color(0xFF287C8B);
}

abstract final class AdminSpace {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

abstract final class AdminRadius {
  static const small = 12.0;
  static const medium = 18.0;
  static const large = 24.0;
  static const hero = 26.0;
  static const pill = 999.0;
}

abstract final class AdminElevation {
  static const heroShadow = <BoxShadow>[
    BoxShadow(
      color: AdminPalette.heroShadow,
      blurRadius: 28,
      offset: Offset(0, 12),
    ),
  ];
}
