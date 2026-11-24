import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_radius.dart';

/// Semantic tone of a [JovxStatusPill].
enum JovxStatusKind { success, warning, danger, gold, neutral }

/// Small rounded label used to show the state of an order, sale or account.
///
/// Use [kind] for the standard tones, or pass [foreground] and [background]
/// when the colors come from data. [fontSize] and [fontWeight] stay
/// configurable because existing screens use slightly different sizes.
class JovxStatusPill extends StatelessWidget {
  const JovxStatusPill({
    super.key,
    required this.label,
    this.kind = JovxStatusKind.neutral,
    this.foreground,
    this.background,
    this.fontSize = 12,
    this.fontWeight = FontWeight.w700,
  });

  final String label;
  final JovxStatusKind kind;
  final Color? foreground;
  final Color? background;
  final double fontSize;
  final FontWeight fontWeight;

  static (Color background, Color foreground) colorsFor(JovxStatusKind kind) =>
      switch (kind) {
        JovxStatusKind.success => (JovxColors.successSoft, JovxColors.success),
        JovxStatusKind.warning => (JovxColors.warningSoft, JovxColors.warning),
        JovxStatusKind.danger => (JovxColors.errorSoft, JovxColors.error),
        JovxStatusKind.gold => (JovxColors.warmSoft, JovxColors.evergreen),
        JovxStatusKind.neutral => (JovxColors.mintSoft, JovxColors.evergreen),
      };

  @override
  Widget build(BuildContext context) {
    final (kindBackground, kindForeground) = colorsFor(kind);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? kindBackground,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground ?? kindForeground,
          fontWeight: fontWeight,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
