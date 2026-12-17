import 'package:flutter/material.dart';

import '../localization/jovx_family_strings.dart';
import 'jovx_gate_sheet.dart';

/// The sheet a family member gets on anything that is the card holder's:
/// «لصاحب البطاقة فقط», one sentence and, by default, a single «حسناً» button.
/// A sibling of the visitor's gate sheet (same [JovxGateSheet]).
Future<void> showHolderOnlySheet(
  BuildContext context, {
  String? body,
  List<JovxGateAction>? actions,
}) => showJovxGateSheet(
  context,
  title: JovxFamilyStrings.holderOnlyTitle,
  body: body ?? JovxFamilyStrings.holderOnlyBody,
  actions:
      actions ??
      [
        JovxGateAction(
          key: const Key('holder-only-close'),
          label: JovxFamilyStrings.holderOnlyClose,
          filled: true,
          onPressed: (sheetContext) => Navigator.of(sheetContext).pop(),
        ),
      ],
);
