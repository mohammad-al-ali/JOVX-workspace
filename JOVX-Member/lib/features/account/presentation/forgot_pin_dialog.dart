import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/localization/jovx_security_strings.dart';
import '../domain/member_pin_repository.dart';
import 'pin_change_controller.dart';
import 'pin_change_fields.dart';

/// Asks for the recovery code that came with the card and a new PIN.
/// Pops `true` once the server stored the new PIN.
class ForgotPinDialog extends StatefulWidget {
  const ForgotPinDialog({super.key, required this.repository, required this.identifier});

  final MemberPinRepository repository;
  final String identifier;

  @override
  State<ForgotPinDialog> createState() => _ForgotPinDialogState();
}

class _ForgotPinDialogState extends State<ForgotPinDialog> {
  late final PinChangeController controller =
      PinChangeController(widget.repository, identifier: widget.identifier);
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _newPin = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    // Nothing typed outlives the dialog.
    for (final field in [_code, _newPin, _confirm]) {
      field.clear();
      field.dispose();
    }
    controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (controller.busy || !(_form.currentState?.validate() ?? false)) return;
    final done = await controller.resetWithRecoveryCode(
      recoveryCode: _code.text,
      newPin: _newPin.text,
    );
    if (done && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final busy = controller.busy;
          return AlertDialog(
            title: Text(JovxSecurityStrings.forgotTitle),
            content: Form(
              key: _form,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(JovxSecurityStrings.forgotIntro),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('forgot-recovery-code'),
                      controller: _code,
                      enabled: !busy,
                      autofocus: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      enableIMEPersonalizedLearning: false,
                      keyboardType: TextInputType.visiblePassword,
                      textCapitalization: TextCapitalization.characters,
                      textDirection: TextDirection.ltr,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(64)],
                      decoration: InputDecoration(
                        labelText: JovxSecurityStrings.recoveryCode,
                        hintText: JovxSecurityStrings.recoveryCodeHint,
                        hintTextDirection: TextDirection.ltr,
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? JovxSecurityStrings.required
                          : JovxFieldRules.isRecoveryCode(value!)
                          ? null
                          : JovxFieldStrings.recoveryCodeInvalid,
                    ),
                    const SizedBox(height: 12),
                    PinField(
                      key: const Key('forgot-new-pin'),
                      controller: _newPin,
                      label: JovxSecurityStrings.newPin,
                      enabled: !busy,
                      validator: (value) {
                        final problem = checkNewPin(value, value);
                        return problem == null ? null : newPinProblemText(problem);
                      },
                    ),
                    const SizedBox(height: 12),
                    PinField(
                      key: const Key('forgot-confirm-pin'),
                      controller: _confirm,
                      label: JovxSecurityStrings.confirmPin,
                      enabled: !busy,
                      onSubmitted: _submit,
                      validator: (value) {
                        final problem = checkNewPin(_newPin.text, value);
                        return problem == NewPinProblem.mismatch ? newPinProblemText(problem!) : null;
                      },
                    ),
                    PinChangeError(controller.failure),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.of(context).pop(false),
                child: Text(JovxSecurityStrings.cancel),
              ),
              FilledButton(
                key: const Key('forgot-submit'),
                onPressed: busy ? null : _submit,
                child: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(JovxSecurityStrings.resetAction),
              ),
            ],
          );
        },
      );
}
