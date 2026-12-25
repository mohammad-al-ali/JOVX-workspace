import 'package:flutter/material.dart';

import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_card_claim_strings.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/utils/jovx_phone_input.dart';
import 'card_claim_controller.dart';

/// Card code, phone and the PIN twice. The member's name is not asked: the
/// seller registered it at the sale.
class CardClaimFormView extends StatefulWidget {
  const CardClaimFormView({super.key, required this.controller});

  final CardClaimController controller;

  @override
  State<CardClaimFormView> createState() => _CardClaimFormViewState();
}

class _CardClaimFormViewState extends State<CardClaimFormView> {
  late final _code = TextEditingController(text: widget.controller.cardCode);
  final _phone = TextEditingController();
  final _pin = TextEditingController();
  final _pinConfirm = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _phone.dispose();
    _pin.dispose();
    _pinConfirm.dispose();
    super.dispose();
  }

  void _submit() => widget.controller.submit(
        cardCode: _code.text,
        phone: _phone.text,
        pin: _pin.text,
        pinConfirmation: _pinConfirm.text,
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final problem = c.problem;
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        const Icon(Icons.credit_card, size: 64),
        const SizedBox(height: 12),
        Text(
          JovxCardClaimStrings.formHeading,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          JovxCardClaimStrings.formIntro,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, height: 1.4),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _code,
          enabled: !c.busy,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: JovxCardClaimStrings.cardCodeLabel,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phone,
          enabled: !c.busy,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          inputFormatters: [jovxPhoneInput],
          decoration: const InputDecoration(
            labelText: JovxCardClaimStrings.phoneLabel,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        _PinField(controller: _pin, label: JovxCardClaimStrings.pinLabel, enabled: !c.busy),
        const SizedBox(height: 12),
        _PinField(controller: _pinConfirm, label: JovxCardClaimStrings.pinConfirmLabel, enabled: !c.busy),
        if (problem != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              JovxCardClaimStrings.problem(problem, retryAfter: c.retryAfter),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: c.busy ? null : _submit,
          child: Text(c.busy ? JovxCardClaimStrings.submitting : JovxCardClaimStrings.submit),
        ),
      ],
    );
  }
}

class _PinField extends StatelessWidget {
  const _PinField({required this.controller, required this.label, required this.enabled});

  final TextEditingController controller;
  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.number,
        obscureText: true,
        maxLength: 6,
        inputFormatters: [const JovxDigitsInputFormatter()],
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), counterText: ''),
      );
}
