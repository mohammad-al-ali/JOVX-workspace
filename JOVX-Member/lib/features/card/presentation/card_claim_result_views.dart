import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_card_claim_strings.dart';
import '../../../core/widgets/jovx_snack.dart';
import 'card_claim_controller.dart';

/// Shown once, only for a membership sold before cards carried a printed code.
class CardClaimRecoveryView extends StatefulWidget {
  const CardClaimRecoveryView({super.key, required this.controller});

  final CardClaimController controller;

  @override
  State<CardClaimRecoveryView> createState() => _CardClaimRecoveryViewState();
}

class _CardClaimRecoveryViewState extends State<CardClaimRecoveryView> {
  bool _saved = false;
  bool _warn = false;

  void _continue() {
    if (!_saved) {
      setState(() => _warn = true);
      return;
    }
    widget.controller.recoverySaved();
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.recoveryCode;
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        const Icon(Icons.shield_outlined, size: 64),
        const SizedBox(height: 12),
        Text(
          JovxCardClaimStrings.recoveryHeading,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          JovxCardClaimStrings.recoveryIntro,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, height: 1.4),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: SelectableText(
              code,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 1.1),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: code));
            if (context.mounted) showJovxSnack(context, JovxCardClaimStrings.recoveryCopied);
          },
          icon: const Icon(Icons.copy),
          label: const Text(JovxCardClaimStrings.recoveryCopy),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _saved,
          onChanged: (v) => setState(() {
            _saved = v == true;
            _warn = false;
          }),
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(JovxCardClaimStrings.recoverySaved),
        ),
        if (_warn)
          const Text(
            JovxCardClaimStrings.recoveryUnconfirmed,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
          ),
        const SizedBox(height: 10),
        FilledButton(onPressed: _continue, child: const Text(JovxCardClaimStrings.recoveryContinue)),
      ],
    );
  }
}

/// The claim is done. The member is not signed in: the button goes back to the
/// sign-in screen.
class CardClaimDoneView extends StatelessWidget {
  const CardClaimDoneView({super.key, required this.onBackToSignIn});

  final VoidCallback onBackToSignIn;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(JovxSpacing.ml),
        children: [
          const SizedBox(height: JovxSpacing.lg),
          const Icon(Icons.check_circle_outline, size: 72, color: Colors.green),
          const SizedBox(height: 14),
          Text(
            JovxCardClaimStrings.doneHeading,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            JovxCardClaimStrings.doneBody,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, height: 1.4),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: onBackToSignIn, child: const Text(JovxCardClaimStrings.doneButton)),
        ],
      );
}
