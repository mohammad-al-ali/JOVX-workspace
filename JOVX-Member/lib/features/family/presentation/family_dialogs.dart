import 'package:flutter/material.dart';

import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../../core/utils/jovx_phone_input.dart';
import '../../../core/widgets/jovx_sheet.dart';
import '../domain/family_repository.dart';
import 'family_controller.dart';

String? _newPinProblem(String pin) => !JovxFieldRules.isPin(pin)
    ? JovxFamilyStrings.pinInvalid
    : JovxFieldRules.isWeakPin(pin)
    ? JovxFieldStrings.pinTooWeak
    : null;

/// Opens the form that adds a family account. It stays up until the server
/// has answered, then shows the sign-in details to hand over.
Future<void> showFamilyAddSheet(
  BuildContext context, {
  required Future<FamilyAddResult> Function(String name, String phone, String pin) onSubmit,
}) => showJovxSheet<void>(
  context: context,
  enableDrag: false,
  builder: (_) => FamilyAddSheet(onSubmit: onSubmit),
);

/// Asks for the name, the phone and the PIN of a new family account and sends
/// them through [onSubmit]. Once the account exists it shows the phone as the
/// server stored it and the PIN the holder just chose; the PIN lives only in
/// this form and is gone when it closes.
class FamilyAddSheet extends StatefulWidget {
  const FamilyAddSheet({super.key, required this.onSubmit});

  final Future<FamilyAddResult> Function(String name, String phone, String pin) onSubmit;

  @override
  State<FamilyAddSheet> createState() => _FamilyAddSheetState();
}

class _FamilyAddSheetState extends State<FamilyAddSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pin = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _nameError;
  String? _phoneError;
  String? _pinError;
  String _error = '';
  FamilyAccount? _created;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final pin = _pin.text.trim();
    setState(() {
      _error = '';
      _nameError = name.isEmpty ? JovxFamilyStrings.nameRequired : null;
      _phoneError = phone.isEmpty
          ? JovxFamilyStrings.phoneRequired
          : JovxFieldRules.isPhone(phone)
          ? null
          : JovxFieldStrings.phoneInvalid;
      _pinError = _newPinProblem(pin);
    });
    if (_nameError != null || _phoneError != null || _pinError != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final result = await widget.onSubmit(name, phone, pin);
    if (!mounted) return;
    final code = result.code;
    setState(() {
      _busy = false;
      _created = result.account;
      if (code == null) return;
      final text = JovxFamilyStrings.error(code);
      switch (code) {
        case 'PIN_TOO_WEAK':
          _pinError = text;
        case 'INVALID_PHONE_NUMBER' || 'PHONE_ALREADY_REGISTERED':
          _phoneError = text;
        default:
          _error = text;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final created = _created;
    return PopScope(
      // Leaving while the account is being created would hide its outcome.
      canPop: !_busy,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: created == null ? _form(context) : _done(context, created),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant, height: 1.45);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _busy ? JovxFamilyStrings.creating : JovxFamilyStrings.addTitle,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        if (_busy) ...[
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: const LinearProgressIndicator(key: Key('family-add-progress'), minHeight: 6),
          ),
          const SizedBox(height: 8),
          Text(JovxFamilyStrings.creatingNote, style: muted),
        ] else
          Text(JovxFamilyStrings.addIntro, style: muted),
        const SizedBox(height: 16),
        TextField(
          key: const Key('family-add-name'),
          controller: _name,
          enabled: !_busy,
          textInputAction: TextInputAction.next,
          maxLength: 100,
          decoration: InputDecoration(labelText: JovxFamilyStrings.name, errorText: _nameError, counterText: ''),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('family-add-phone'),
          controller: _phone,
          enabled: !_busy,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.next,
          inputFormatters: [jovxPhoneInput],
          decoration: InputDecoration(
            labelText: JovxFamilyStrings.phone,
            hintText: JovxFamilyStrings.phoneExample,
            hintTextDirection: TextDirection.ltr,
            helperText: JovxFamilyStrings.phoneHelp,
            helperMaxLines: 2,
            errorText: _phoneError,
            errorMaxLines: 2,
          ),
        ),
        const SizedBox(height: 12),
        _PinField(
          fieldKey: const Key('family-add-pin'),
          controller: _pin,
          enabled: !_busy,
          obscure: _obscure,
          errorText: _pinError,
          onToggle: () => setState(() => _obscure = !_obscure),
          onSubmitted: _submit,
        ),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            _error,
            key: const Key('family-add-error'),
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: Text(JovxFamilyStrings.cancel),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                key: const Key('family-add-submit'),
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? JovxFamilyStrings.creating : JovxFamilyStrings.create),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _done(BuildContext context, FamilyAccount account) {
    final name = account.name.isEmpty ? JovxFamilyStrings.memberDefaultName : account.name;
    const label = TextStyle(color: JovxColors.evergreen, fontSize: 12, fontWeight: FontWeight.w600);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: JovxColors.emerald,
              child: Icon(Icons.check_rounded, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                JovxFamilyStrings.createdTitle(name),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: JovxColors.mintSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: JovxColors.mint),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(JovxFamilyStrings.createdPhone, style: label),
              Text(
                JovxMemberPresentation.phone(account.phone),
                key: const Key('family-created-phone'),
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: JovxColors.evergreen, fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const Divider(height: 20, color: JovxColors.mint),
              Text(JovxFamilyStrings.createdPin, style: label),
              Text(
                _pin.text.trim(),
                key: const Key('family-created-pin'),
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: JovxColors.evergreen,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          JovxFamilyStrings.createdNote,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45),
        ),
        const SizedBox(height: 18),
        FilledButton(
          key: const Key('family-created-done'),
          onPressed: () => Navigator.pop(context),
          child: Text(JovxFamilyStrings.done),
        ),
      ],
    );
  }
}

/// Asks the holder for a new PIN for one family account. Pops `true` once it is saved.
class FamilyPinDialog extends StatefulWidget {
  const FamilyPinDialog({super.key, required this.onSubmit});

  final Future<String?> Function(String pin) onSubmit;

  @override
  State<FamilyPinDialog> createState() => _FamilyPinDialogState();
}

class _FamilyPinDialogState extends State<FamilyPinDialog> {
  final _pin = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final pin = _pin.text.trim();
    final problem = _newPinProblem(pin);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final code = await widget.onSubmit(pin);
    if (!mounted) return;
    if (code == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _error = JovxFamilyStrings.error(code);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(JovxFamilyStrings.resetTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              JovxFamilyStrings.resetNote,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45),
            ),
            const SizedBox(height: 12),
            _PinField(
              fieldKey: const Key('family-reset-pin'),
              controller: _pin,
              enabled: !_busy,
              obscure: _obscure,
              errorText: _error,
              onToggle: () => setState(() => _obscure = !_obscure),
              onSubmitted: _submit,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(JovxFamilyStrings.cancel),
          ),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? JovxFamilyStrings.saving : JovxFamilyStrings.save),
          ),
        ],
      ),
    );
  }
}

/// A six-digit PIN the holder chooses for someone else, so it can be shown while typing.
class _PinField extends StatelessWidget {
  const _PinField({
    required this.fieldKey,
    required this.controller,
    required this.enabled,
    required this.obscure,
    required this.onToggle,
    required this.onSubmitted,
    this.errorText,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final bool enabled;
  final bool obscure;
  final VoidCallback onToggle;
  final VoidCallback onSubmitted;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: fieldKey,
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      obscureText: obscure,
      maxLength: 6,
      textInputAction: TextInputAction.done,
      inputFormatters: [const JovxDigitsInputFormatter()],
      onSubmitted: (_) => onSubmitted(),
      decoration: InputDecoration(
        labelText: JovxFamilyStrings.pin,
        counterText: '',
        errorText: errorText,
        errorMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: obscure ? JovxFamilyStrings.showPin : JovxFamilyStrings.hidePin,
          onPressed: onToggle,
          icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        ),
      ),
    );
  }
}
