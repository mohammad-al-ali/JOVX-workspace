import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/admin_tokens.dart';
import 'admin_widgets.dart';

/// Shows a PIN administration has just set, once: it can be copied here and is not shown again.
Future<void> showNewPin(
  BuildContext context, {
  required Key pinKey,
  required String pin,
  required String title,
  required String note,
  required String copyText,
  required String copyLabel,
  required String copiedNote,
  required String doneLabel,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (dialog) => AlertDialog(
    title: Text(title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(note),
        const SizedBox(height: AdminSpace.md),
        SelectableText(
          pin,
          key: pinKey,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: 6,
            color: AdminPalette.forest,
          ),
        ),
      ],
    ),
    actions: [
      TextButton.icon(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: copyText));
          if (dialog.mounted) showAdminSnack(dialog, copiedNote);
        },
        icon: const Icon(Icons.copy),
        label: Text(copyLabel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(dialog),
        child: Text(doneLabel),
      ),
    ],
  ),
);
