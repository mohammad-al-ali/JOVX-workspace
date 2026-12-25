import 'package:flutter/material.dart';

/// JOVX Visual Identity V3 — production color roles.
///
/// Evergreen carries trust/authority, Emerald carries intelligence/action,
/// Mint supports calm interactive surfaces, and Warm Accent is intentionally
/// reserved for reward/value emphasis.
abstract final class JovxColors {
  static const evergreen = Color(0xFF0F3D32);
  static const emerald = Color(0xFF16C47F);
  static const mint = Color(0xFFC9F1E6);
  static const warmAccent = Color(0xFFE4A93A);

  static const ink = Color(0xFF0D1110);
  static const charcoal = Color(0xFF1E2426);
  static const gray = Color(0xFF6B7470);
  static const lightGray = Color(0xFFE6ECE9);
  static const softWhite = Color(0xFFFAF7F0);
  static const white = Color(0xFFFFFFFF);

  static const mintSoft = Color(0xFFEAF8F3);
  static const warmSoft = Color(0xFFF8EED8);
  static const darkSurface = Color(0xFF163F36);
  static const darkCanvas = Color(0xFF0A211B);

  static const success = Color(0xFF12865C);
  static const warning = Color(0xFFB77916);
  static const error = Color(0xFFB42318);
  static const info = Color(0xFF287C8B);

  // Soft tints for status backgrounds and pale surfaces.
  static const successSoft = Color(0xFFE7F4EC);
  static const warningSoft = Color(0xFFFFF4E5);
  static const errorSoft = Color(0xFFFDECEC);
  static const mintTint = Color(0xFFE8F2ED);
  static const paleCanvas = Color(0xFFF8F9F6);

  static const softGray = Color(0xFFF1F5F3);

  /// Every button that opens WhatsApp (`JovxWhatsappButton`): the light green
  /// of the brand panels, so it belongs to the app's own greens (owner decision
  /// 2026-12-24). White words on it stay readable (5.2:1).
  static const whatsapp = brandGreenLight;

  // Brand panel family: the colours of the Home savings card, shared by every
  // green panel so they read as one family (owner decision 2026-12-08).
  /// Text and icons on a green panel.
  static const brandCream = Color(0xFFFFF9EE);
  static const brandGold = Color(0xFFE8C66B);
  static const brandForest = Color(0xFF07543B);

  /// Text and icons on [brandGold].
  static const onBrandGold = Color(0xFF063E2D);

  /// The two ends of the green panel gradient; the middle is [evergreen].
  static const brandGreenLight = Color(0xFF207A59);
  static const brandGreenDeep = Color(0xFF092C27);

  /// A round cream-on-green button: its fill and its ring.
  static const brandCreamFill = Color(0x24FFF9EE);
  static const brandCreamRing = Color(0x40FFF9EE);
}
