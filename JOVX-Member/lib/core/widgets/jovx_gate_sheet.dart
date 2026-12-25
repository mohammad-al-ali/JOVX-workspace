import 'package:flutter/material.dart';

import 'jovx_sheet.dart';
import 'jovx_whatsapp_button.dart';

/// One button of a [JovxGateSheet].
class JovxGateAction {
  const JovxGateAction({
    required this.key,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.whatsapp = false,
  });

  final Key key;
  final String label;

  /// Receives the sheet's own context so the action can close the sheet first.
  final void Function(BuildContext sheetContext) onPressed;

  /// The main button of the sheet (filled); the others are outlined.
  final bool filled;

  /// The button opens WhatsApp: it is the app's one WhatsApp button.
  final bool whatsapp;
}

/// Opens a [JovxGateSheet] on the shared [showJovxSheet].
Future<void> showJovxGateSheet(
  BuildContext context, {
  required String title,
  required String body,
  required List<JovxGateAction> actions,
}) => showJovxSheet<void>(
  context: context,
  builder: (_) => JovxGateSheet(title: title, body: body, actions: actions),
);

/// A small sheet that stops an action: a title, one sentence and buttons, one
/// under the other so they never crowd each other at any text size. The
/// visitor's gate and the family member's gate share it.
class JovxGateSheet extends StatelessWidget {
  const JovxGateSheet({
    super.key,
    required this.title,
    required this.body,
    required this.actions,
  });

  final String title;
  final String body;
  final List<JovxGateAction> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 4, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            key: const Key('gate-sheet-title'),
            textAlign: TextAlign.center,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            key: const Key('gate-sheet-body'),
            textAlign: TextAlign.center,
            style: text.bodyMedium,
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            JovxGateButton(action: actions[i]),
          ],
        ],
      ),
    );
  }

}

/// A full-width button of a gate: filled for the main action, outlined for the
/// others, at least 50 high.
class JovxGateButton extends StatelessWidget {
  const JovxGateButton({super.key, required this.action});

  final JovxGateAction action;

  @override
  Widget build(BuildContext context) {
    const size = Size.fromHeight(50);
    final label = Text(action.label, textAlign: TextAlign.center);
    void tap() => action.onPressed(context);
    if (action.whatsapp) {
      return JovxWhatsappButton(key: action.key, onPressed: tap, label: action.label);
    }
    return action.filled
        ? FilledButton(
            key: action.key,
            onPressed: tap,
            style: FilledButton.styleFrom(minimumSize: size),
            child: label,
          )
        : OutlinedButton(
            key: action.key,
            onPressed: tap,
            style: OutlinedButton.styleFrom(minimumSize: size),
            child: label,
          );
  }
}
