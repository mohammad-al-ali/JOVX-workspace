import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import 'member_file_controller.dart';
import 'member_strings.dart';

/// Confirms linking the scanned [cardCode] in place of the member's card; true
/// when the server did it. A refusal is shown in the dialog.
Future<bool> showMemberCardReplace(
  BuildContext context,
  MemberFileController controller,
  String cardCode,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _MemberCardReplaceDialog(controller, cardCode),
    ) ??
    false;

class _MemberCardReplaceDialog extends StatefulWidget {
  const _MemberCardReplaceDialog(this.controller, this.cardCode);

  final MemberFileController controller;
  final String cardCode;

  @override
  State<_MemberCardReplaceDialog> createState() =>
      _MemberCardReplaceDialogState();
}

class _MemberCardReplaceDialogState extends State<_MemberCardReplaceDialog> {
  final _recoveryCode = TextEditingController();
  bool _saving = false;
  String? _refusal;

  @override
  void dispose() {
    _recoveryCode.dispose();
    super.dispose();
  }

  Future<void> _replace() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _refusal = null;
    });
    final done = await widget.controller.replaceCard(
      cardCode: widget.cardCode,
      recoveryCode: _recoveryCode.text,
    );
    if (!mounted) return;
    if (done) {
      Navigator.pop(context, true);
      return;
    }
    final reason = widget.controller.changeFailure;
    setState(() {
      _saving = false;
      _refusal = reason == null ? null : MemberStrings.changeFailure(reason);
    });
  }

  @override
  Widget build(BuildContext context) {
    final refusal = _refusal;
    return AlertDialog(
      title: const Text(MemberStrings.replaceCard),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(MemberStrings.newCard),
            Text(
              widget.cardCode,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AdminSpace.md),
            const Text(MemberStrings.replaceNote),
            const SizedBox(height: AdminSpace.md),
            TextField(
              key: const Key('member-replace-recovery'),
              controller: _recoveryCode,
              enabled: !_saving,
              textDirection: TextDirection.ltr,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              textCapitalization: TextCapitalization.characters,
              maxLength: 64,
              decoration: const InputDecoration(
                labelText: MemberStrings.newRecoveryCode,
                helperText: MemberStrings.newRecoveryCodeHelp,
                helperMaxLines: 2,
                counterText: '',
              ),
            ),
            if (refusal != null)
              Text(
                refusal,
                key: const Key('member-replace-error'),
                style: const TextStyle(color: AdminPalette.danger),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text(MemberStrings.cancel),
        ),
        FilledButton(
          key: const Key('member-replace-confirm'),
          onPressed: _saving ? null : _replace,
          child: const Text(MemberStrings.replaceConfirm),
        ),
      ],
    );
  }
}
