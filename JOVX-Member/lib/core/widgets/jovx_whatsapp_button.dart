import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_component_metrics.dart';
import '../design/jovx_radius.dart';
import '../design/jovx_spacing.dart';
import '../design/jovx_typography.dart';
import '../localization/jovx_whatsapp_strings.dart';

/// The one button that opens WhatsApp, everywhere in the app: the WhatsApp
/// mark on [JovxColors.whatsapp] (owner decision 2026-12-24). A screen picks
/// the words and the size, never the look.
class JovxWhatsappButton extends StatelessWidget {
  /// Null turns the button off (a request is on its way).
  final VoidCallback? onPressed;
  final String? _label;
  String get label => _label ?? JovxWhatsappStrings.button;

  /// The small size, for a row of actions.
  final bool compact;

  const JovxWhatsappButton({
    super.key,
    required this.onPressed,
    String? label,
    this.compact = false,
  }) : _label = label;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: JovxColors.whatsapp,
      foregroundColor: JovxColors.white,
      minimumSize: Size(
        JovxComponentMetrics.touchTarget,
        compact
            ? JovxComponentMetrics.compactButtonHeight
            : JovxComponentMetrics.buttonHeight,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? JovxSpacing.xs : JovxSpacing.sm,
        vertical: compact ? 0 : JovxSpacing.xs,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JovxRadii.md),
      ),
      textStyle: compact
          ? JovxTypography.buttonLabel.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            )
          : JovxTypography.buttonLabel,
    ),
    icon: Icon(PhosphorIcons.whatsappLogoFill, size: compact ? 18 : 20),
    label: Text(
      label,
      textAlign: TextAlign.center,
      maxLines: compact ? 1 : null,
      overflow: compact ? TextOverflow.ellipsis : null,
    ),
  );
}
