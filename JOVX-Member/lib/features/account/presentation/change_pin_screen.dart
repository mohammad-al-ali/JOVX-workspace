import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_security_strings.dart';
import '../data/api_member_pin_repository.dart';
import '../domain/member_pin_repository.dart';
import 'forgot_pin_dialog.dart';
import 'pin_change_controller.dart';
import 'pin_change_fields.dart';

/// The member changes the PIN with the current one, or, having forgotten it,
/// with the recovery code that came with the card.
///
/// Either way the server ends every session, so [onPinChanged] must take the
/// member to sign-in. Without it the screen just closes.
class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({
    super.key,
    required this.identifier,
    this.repository,
    this.onPinChanged,
    this.allowRecovery = true,
  });

  /// The «forgot the PIN» route (the card's recovery code). A family member
  /// has none: the holder resets his PIN.
  final bool allowRecovery;

  /// The member number or phone the recovery code is checked against.
  final String identifier;
  final MemberPinRepository? repository;
  final Future<void> Function()? onPinChanged;

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  late final MemberPinRepository repository = widget.repository ?? ApiMemberPinRepository();
  late final PinChangeController controller =
      PinChangeController(repository, identifier: widget.identifier);
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _newPin = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    // Nothing typed outlives the screen.
    for (final field in [_current, _newPin, _confirm]) {
      field.clear();
      field.dispose();
    }
    controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (controller.busy || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final done = await controller.changePin(currentPin: _current.text, newPin: _newPin.text);
    if (done) await _finish(afterReset: false);
  }

  Future<void> _forgot() async {
    final done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ForgotPinDialog(repository: repository, identifier: widget.identifier),
    );
    if (done == true) await _finish(afterReset: true);
  }

  /// The session is gone on the server: say so, then leave for sign-in.
  Future<void> _finish({required bool afterReset}) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => AlertDialog(
        key: const Key('pin-changed'),
        title: const Text(JovxSecurityStrings.doneTitle),
        content: Text(
          afterReset
              ? '${JovxSecurityStrings.doneNote}\n\n${JovxSecurityStrings.resetDoneNote}'
              : JovxSecurityStrings.doneNote,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: const Text(JovxSecurityStrings.ok),
          ),
        ],
      ),
    );
    final leave = widget.onPinChanged;
    if (leave != null) {
      await leave();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: JovxColors.softWhite,
        appBar: const JovxMemberBar(title: JovxSecurityStrings.changePinTitle),
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final busy = controller.busy;
            return Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                children: [
                  const Text(JovxSecurityStrings.changePinIntro),
                  const SizedBox(height: 16),
                  PinField(
                    key: const Key('current-pin'),
                    controller: _current,
                    label: JovxSecurityStrings.currentPin,
                    enabled: !busy,
                    validator: (value) =>
                        RegExp(r'^\d{6}$').hasMatch(value) ? null : JovxSecurityStrings.pinSixDigits,
                  ),
                  if (widget.allowRecovery)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const Key('forgot-pin'),
                        onPressed: busy ? null : _forgot,
                        child: const Text(JovxSecurityStrings.forgotPin),
                      ),
                    ),
                  PinField(
                    key: const Key('new-pin'),
                    controller: _newPin,
                    label: JovxSecurityStrings.newPin,
                    enabled: !busy,
                    validator: (value) {
                      final problem = checkNewPin(value, value, currentPin: _current.text);
                      return problem == null ? null : newPinProblemText(problem);
                    },
                  ),
                  const SizedBox(height: 12),
                  PinField(
                    key: const Key('confirm-pin'),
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
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('change-pin-submit'),
                    onPressed: busy ? null : _submit,
                    child: busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(JovxSecurityStrings.save),
                  ),
                ],
              ),
            );
          },
        ),
      );
}
