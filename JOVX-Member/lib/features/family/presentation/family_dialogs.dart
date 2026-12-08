import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/jovx_family_strings.dart';

final _pinPattern = RegExp(r'^[0-9]{6}$');

/// Asks for the name, the phone and the PIN of a new family account and sends them
/// through [onSubmit], which answers a failure code or null. Pops `true` on success.
class FamilyAddDialog extends StatefulWidget {
  const FamilyAddDialog({super.key, required this.onSubmit});

  final Future<String?> Function(String name, String phone, String pin) onSubmit;

  @override
  State<FamilyAddDialog> createState() => _FamilyAddDialogState();
}

class _FamilyAddDialogState extends State<FamilyAddDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pin = TextEditingController();
  bool _busy = false;
  String _error = '';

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
    if (name.isEmpty || phone.isEmpty || !_pinPattern.hasMatch(pin)) {
      setState(() => _error = JovxFamilyStrings.fillAll);
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    final code = await widget.onSubmit(name, phone, pin);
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
    return AlertDialog(
      title: const Text(JovxFamilyStrings.addTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: JovxFamilyStrings.name),
            ),
            TextField(
              controller: _phone,
              enabled: !_busy,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: JovxFamilyStrings.phone),
            ),
            _PinField(controller: _pin, enabled: !_busy),
            const SizedBox(height: 10),
            const Text(JovxFamilyStrings.pinHint, textAlign: TextAlign.center),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(_error, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text(JovxFamilyStrings.cancel),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text(JovxFamilyStrings.create),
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
  String _error = '';

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final pin = _pin.text.trim();
    if (!_pinPattern.hasMatch(pin)) {
      setState(() => _error = JovxFamilyStrings.pinInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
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
    return AlertDialog(
      title: const Text(JovxFamilyStrings.resetTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PinField(controller: _pin, enabled: !_busy),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(_error, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text(JovxFamilyStrings.cancel),
        ),
        FilledButton(onPressed: _busy ? null : _submit, child: const Text(JovxFamilyStrings.save)),
      ],
    );
  }
}

class _PinField extends StatelessWidget {
  const _PinField({required this.controller, required this.enabled});

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      obscureText: true,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(labelText: JovxFamilyStrings.pin, counterText: ''),
    );
  }
}
