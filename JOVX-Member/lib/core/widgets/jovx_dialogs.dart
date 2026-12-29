import 'package:flutter/material.dart';

import '../design/jovx_button_styles.dart';
import '../design/jovx_colors.dart';
import '../design/jovx_spacing.dart';
import '../design/jovx_typography.dart';
import '../localization/jovx_l10n.dart';

const _contentWidth = 320.0;

/// Standard two-button confirmation dialog: the question, what it means, and
/// two buttons of the same size, cancel first.
///
/// [destructive] paints the confirm button and [icon] red, for a step the user
/// should stop at (signing out, deleting, stopping an employee).
///
/// Returns `true` only when the user taps the confirm button; dismissing the
/// dialog or tapping cancel returns `false`.
Future<bool> showJovxConfirm(
  BuildContext context, {
  required String title,
  required String body,
  String? confirmText,
  String? cancelText,
  IconData? icon,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: icon == null
          ? null
          : _ConfirmIcon(icon: icon, destructive: destructive),
      title: Text(title, textAlign: TextAlign.center),
      titleTextStyle: JovxTypography.cardTitle,
      // One width for every question, however short its words.
      content: SizedBox(
        width: _contentWidth,
        child: Text(body, textAlign: TextAlign.center),
      ),
      contentTextStyle: JovxTypography.body.copyWith(color: JovxColors.gray),
      insetPadding: const EdgeInsets.all(JovxSpacing.lg),
      actionsPadding: const EdgeInsets.fromLTRB(
        JovxSpacing.md,
        0,
        JovxSpacing.md,
        JovxSpacing.md,
      ),
      actions: [
        _ConfirmButtons(
          cancel: OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: JovxButtonStyles.secondary,
            child: Text(cancelText ?? jovxL10n.commonBack, textAlign: TextAlign.center),
          ),
          confirm: FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: destructive
                ? JovxButtonStyles.destructive
                : JovxButtonStyles.primary,
            child: Text(confirmText ?? jovxL10n.commonConfirm, textAlign: TextAlign.center),
          ),
        ),
      ],
    ),
  );
  return result == true;
}

class _ConfirmIcon extends StatelessWidget {
  final IconData icon;
  final bool destructive;

  const _ConfirmIcon({required this.icon, required this.destructive});

  @override
  Widget build(BuildContext context) => Center(
    child: CircleAvatar(
      radius: 28,
      backgroundColor: destructive ? JovxColors.errorSoft : JovxColors.mintSoft,
      child: Icon(
        icon,
        size: 26,
        color: destructive ? JovxColors.error : JovxColors.brandForest,
      ),
    ),
  );
}

/// The two buttons, side by side; one above the other for large text.
class _ConfirmButtons extends StatelessWidget {
  static const _sideBySideMaxScale = 1.3;

  final Widget cancel, confirm;

  const _ConfirmButtons({required this.cancel, required this.confirm});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(14) / 14 > _sideBySideMaxScale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          confirm,
          const SizedBox(height: JovxSpacing.xs),
          cancel,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: cancel),
          const SizedBox(width: JovxSpacing.xs),
          Expanded(child: confirm),
        ],
      ),
    );
  }
}
