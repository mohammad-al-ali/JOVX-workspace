import 'package:flutter/material.dart';

import 'card_strings.dart';

/// What the staff member confirmed in [CardEntryDialog].
typedef CardEntry = ({String code, String batchLabel});

/// Asks for the printed code of one card and the batch to register it under.
/// The code is prefilled after a scan, the batch with the one used last.
class CardEntryDialog extends StatefulWidget {
  const CardEntryDialog({super.key, this.code = '', this.batchLabel = ''});

  final String code, batchLabel;

  @override
  State<CardEntryDialog> createState() => _CardEntryDialogState();
}

class _CardEntryDialogState extends State<CardEntryDialog> {
  late final code = TextEditingController(text: widget.code);
  late final batch = TextEditingController(text: widget.batchLabel);

  bool get _complete =>
      code.text.trim().isNotEmpty && batch.text.trim().isNotEmpty;

  @override
  void dispose() {
    code.dispose();
    batch.dispose();
    super.dispose();
  }

  void submit() {
    if (!_complete) return;
    Navigator.pop<CardEntry>(context, (
      code: code.text.trim(),
      batchLabel: batch.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(CardStrings.entryTitle),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('card-entry-code'),
            controller: code,
            textDirection: TextDirection.ltr,
            autofocus: widget.code.isEmpty,
            autocorrect: false,
            enableSuggestions: false,
            maxLength: 200,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: CardStrings.entryCode,
              counterText: '',
            ),
          ),
          TextField(
            key: const Key('card-entry-batch'),
            controller: batch,
            autofocus: widget.code.isNotEmpty && widget.batchLabel.isEmpty,
            maxLength: 100,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => submit(),
            decoration: const InputDecoration(
              labelText: CardStrings.entryBatch,
              helperText: CardStrings.entryBatchHelp,
              counterText: '',
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(CardStrings.back),
      ),
      FilledButton(
        onPressed: _complete ? submit : null,
        child: const Text(CardStrings.entrySubmit),
      ),
    ],
  );
}
