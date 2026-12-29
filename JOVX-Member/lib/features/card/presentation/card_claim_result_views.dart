import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_card_claim_strings.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../domain/card_claim_repository.dart';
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
        Text(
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
          label: Text(JovxCardClaimStrings.recoveryCopy),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _saved,
          onChanged: (v) => setState(() {
            _saved = v == true;
            _warn = false;
          }),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(JovxCardClaimStrings.recoverySaved),
        ),
        if (_warn)
          Text(
            JovxCardClaimStrings.recoveryUnconfirmed,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
          ),
        const SizedBox(height: 10),
        FilledButton(onPressed: _continue, child: Text(JovxCardClaimStrings.recoveryContinue)),
      ],
    );
  }
}

/// The server is being asked about the card.
class CardCheckingView extends StatelessWidget {
  const CardCheckingView({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 18),
          Text(JovxCardClaimStrings.checking, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

/// The card cannot go on: suspended, not a member's card, or no answer. There is
/// always a way out: again, or the phone number.
class CardStoppedView extends StatelessWidget {
  const CardStoppedView({super.key, required this.controller, required this.onUsePhone});

  final CardClaimController controller;
  final VoidCallback onUsePhone;

  @override
  Widget build(BuildContext context) {
    final problem = controller.problem ?? CardClaimProblem.unknown;
    final suspended = problem == CardClaimProblem.suspended;
    final phone = Text(JovxCardClaimStrings.usePhone);
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        const SizedBox(height: JovxSpacing.lg),
        Icon(
          suspended ? Icons.block : Icons.info_outline,
          size: 64,
          color: suspended ? JovxColors.error : JovxColors.gray,
        ),
        const SizedBox(height: 14),
        Text(
          suspended
              ? JovxCardClaimStrings.suspendedUsePhone
              : JovxCardClaimStrings.problem(problem, retryAfter: controller.retryAfter),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.5),
        ),
        const SizedBox(height: 24),
        if (suspended)
          FilledButton(onPressed: onUsePhone, child: phone)
        else ...[
          FilledButton(
            onPressed: controller.canRetry ? controller.retry : controller.again,
            child: Text(controller.canRetry ? JovxCardClaimStrings.retry : JovxCardClaimStrings.rescan),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: onUsePhone, child: phone),
        ],
      ],
    );
  }
}
