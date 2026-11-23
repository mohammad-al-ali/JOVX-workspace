import 'package:flutter/material.dart';
import '../../../core/design/jovx_colors.dart';

/// Shared badge colors only. Partner cover photographs come from image_url.
abstract final class PartnerCoverTemplate {
  // Stable across home, partner list, details, searches and sorting.
  static bool isBeige(String name) =>
      name.trim().runes.fold<int>(0, (hash, rune) => (hash * 31 + rune) & 0x7fffffff).isOdd;
  static Color discountBackground(String name) =>
      isBeige(name) ? JovxColors.evergreen : const Color(0xFFF5E5C9);
  static Color discountForeground(String name) =>
      isBeige(name) ? Colors.white : JovxColors.evergreen;

  static Color? accentFor(String name) =>
      name.trim().isNotEmpty ? JovxColors.evergreen : null;
}
