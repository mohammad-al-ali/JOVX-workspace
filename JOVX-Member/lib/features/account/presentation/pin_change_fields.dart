import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/localization/jovx_security_strings.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../domain/member_pin_repository.dart';

/// A six-digit PIN input: hidden, digits only, left to right.
class PinField extends StatelessWidget {
  const PinField({
    super.key,
    required this.controller,
    required this.label,
    required this.enabled,
    this.validator,
    this.autofocus = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final String? Function(String value)? validator;
  final bool autofocus;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        enabled: enabled,
        autofocus: autofocus,
        obscureText: true,
        enableSuggestions: false,
        autocorrect: false,
        keyboardType: TextInputType.number,
        textDirection: TextDirection.ltr,
        textInputAction: onSubmitted == null ? TextInputAction.next : TextInputAction.done,
        inputFormatters: [
          const JovxDigitsInputFormatter(),
          LengthLimitingTextInputFormatter(6),
        ],
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        validator: (value) {
          final text = value ?? '';
          if (text.isEmpty) return JovxSecurityStrings.required;
          return validator?.call(text);
        },
        onFieldSubmitted: (_) => onSubmitted?.call(),
      );
}

String newPinProblemText(NewPinProblem problem) => switch (problem) {
      NewPinProblem.notSixDigits => JovxSecurityStrings.pinSixDigits,
      NewPinProblem.tooWeak => JovxFieldStrings.pinTooWeak,
      NewPinProblem.mismatch => JovxSecurityStrings.pinMismatch,
      NewPinProblem.sameAsCurrent => JovxSecurityStrings.pinSameAsCurrent,
    };

String pinChangeFailureText(PinChangeFailure failure) => switch (failure) {
      PinChangeFailure.currentPinIncorrect => JovxSecurityStrings.currentPinIncorrect,
      PinChangeFailure.pinUnchanged => JovxSecurityStrings.pinSameAsCurrent,
      PinChangeFailure.invalidPin => JovxSecurityStrings.invalidPin,
      PinChangeFailure.invalidRecovery => JovxSecurityStrings.invalidRecovery,
      PinChangeFailure.locked => JovxSecurityStrings.locked,
      PinChangeFailure.rateLimited => JovxSecurityStrings.rateLimited,
      PinChangeFailure.busy => JovxSecurityStrings.busy,
      PinChangeFailure.sessionEnded => JovxSecurityStrings.sessionEnded,
      PinChangeFailure.network => JovxSecurityStrings.network,
      PinChangeFailure.unknown => JovxSecurityStrings.unknown,
    };

/// The refusal of the last attempt, under the fields.
class PinChangeError extends StatelessWidget {
  const PinChangeError(this.failure, {super.key});

  final PinChangeFailure? failure;

  @override
  Widget build(BuildContext context) {
    final failure = this.failure;
    if (failure == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        pinChangeFailureText(failure),
        key: const Key('pin-change-error'),
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w700),
      ),
    );
  }
}
