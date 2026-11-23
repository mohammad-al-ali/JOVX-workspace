import 'package:flutter/material.dart';

/// Standard two-button confirmation dialog.
///
/// Returns `true` only when the user taps the confirm button; dismissing the
/// dialog or tapping cancel returns `false`. Styling comes from the theme.
Future<bool> showJovxConfirm(
  BuildContext context, {
  required String title,
  required String body,
  String confirmText = 'تأكيد',
  String cancelText = 'رجوع',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(cancelText),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  return result == true;
}
