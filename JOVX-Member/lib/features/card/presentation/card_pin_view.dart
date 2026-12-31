import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_card_claim_strings.dart';
import '../../../core/localization/jovx_l10n.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../auth/presentation/pin_recovery_screen.dart';
import '../domain/card_claim_repository.dart';

/// The PIN of a card the server knows. The sixth digit sends it.
class CardPinView extends StatefulWidget {
  const CardPinView({super.key, required this.app, required this.onSubmit, this.justActivated = false});

  final JovxController app;

  /// True once signed in; otherwise [JovxController.error] says why.
  final Future<bool> Function(String pin) onSubmit;
  final bool justActivated;

  @override
  State<CardPinView> createState() => _CardPinViewState();
}

class _CardPinViewState extends State<CardPinView> {
  final _pin = TextEditingController();
  final _focus = FocusNode();
  bool _sending = false;

  /// Only what this screen's own attempt answered, never an error left by another.
  String _error = '';

  @override
  void dispose() {
    _pin.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending) return;
    if (!CardClaimRules.isPin(_pin.text)) {
      setState(() => _error = JovxCardClaimStrings.problem(CardClaimProblem.pinFormat));
      return;
    }
    setState(() {
      _sending = true;
      _error = '';
    });
    final signedIn = await widget.onSubmit(_pin.text);
    if (!mounted || signedIn) return;
    setState(() {
      _sending = false;
      _error = widget.app.error;
      _pin.clear();
    });
    _focus.requestFocus();
  }

  void _changed(String value) {
    if (_error.isNotEmpty) setState(() => _error = '');
    if (value.length == 6) _submit();
  }

  @override
  Widget build(BuildContext context) {
    final text = JovxEntryStrings(widget.app.appLanguage);
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        Icon(
          widget.justActivated ? Icons.check_circle_outline : Icons.credit_card,
          size: 64,
          color: JovxColors.emerald,
        ),
        const SizedBox(height: 12),
        Text(
          widget.justActivated ? JovxCardClaimStrings.doneHeading : JovxCardClaimStrings.pinHeading,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          widget.justActivated ? JovxCardClaimStrings.pinIntroActivated : JovxCardClaimStrings.pinIntro,
          textAlign: TextAlign.center,
          style: const TextStyle(color: JovxColors.gray, height: 1.4),
        ),
        const SizedBox(height: 20),
        TextField(
          key: const Key('card-pin'),
          controller: _pin,
          focusNode: _focus,
          autofocus: true,
          // Read-only while sending keeps the keyboard up, so a wrong PIN is typed again at once.
          readOnly: _sending,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontSize: 26, letterSpacing: 12, fontWeight: FontWeight.w700),
          autofillHints: const [AutofillHints.password],
          inputFormatters: const [JovxDigitsInputFormatter()],
          onChanged: _changed,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: JovxCardClaimStrings.pinLabel,
            border: const OutlineInputBorder(),
            counterText: '',
          ),
        ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error,
              key: const Key('card-pin-error'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: JovxColors.error, fontWeight: FontWeight.w700),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _sending ? null : _submit,
          child: _sending
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2))
              : Text(text.memberLogin),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: _sending
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Directionality(
                      textDirection: jovxTextDirection,
                      child: const PinRecoveryScreen(),
                    ),
                  ),
                ),
          child: Text(text.forgotPin),
        ),
      ],
    );
  }
}
