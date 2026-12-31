import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import 'member_file_controller.dart';
import 'member_strings.dart';

/// Edits the member's name and phone; true when the server saved them. A
/// refusal is shown in the dialog, so nothing typed is lost.
Future<bool> showMemberEdit(
  BuildContext context,
  MemberFileController controller,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _MemberEditDialog(controller),
    ) ??
    false;

class _MemberEditDialog extends StatefulWidget {
  const _MemberEditDialog(this.controller);

  final MemberFileController controller;

  @override
  State<_MemberEditDialog> createState() => _MemberEditDialogState();
}

class _MemberEditDialogState extends State<_MemberEditDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.controller.file?.name);
  late final _phone = TextEditingController(
    text: widget.controller.file?.phone,
  );
  bool _saving = false;
  String? _refusal;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _refusal = null;
    });
    final done = await widget.controller.updateIdentity(
      name: _name.text,
      phone: _phone.text,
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

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? MemberStrings.required : null;

  @override
  Widget build(BuildContext context) {
    final refusal = _refusal;
    return AlertDialog(
      title: const Text(MemberStrings.edit),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('member-edit-name'),
                controller: _name,
                enabled: !_saving,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: MemberStrings.nameLabel,
                  counterText: '',
                ),
                validator: _required,
              ),
              const SizedBox(height: AdminSpace.md),
              TextFormField(
                key: const Key('member-edit-phone'),
                controller: _phone,
                enabled: !_saving,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                maxLength: 64,
                decoration: const InputDecoration(
                  labelText: MemberStrings.phoneLabel,
                  counterText: '',
                ),
                validator: _required,
              ),
              const SizedBox(height: AdminSpace.md),
              const Text(MemberStrings.editNote),
              if (refusal != null)
                Text(
                  refusal,
                  key: const Key('member-edit-error'),
                  style: const TextStyle(color: AdminPalette.danger),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text(MemberStrings.cancel),
        ),
        FilledButton(
          key: const Key('member-edit-save'),
          onPressed: _saving ? null : _save,
          child: const Text(MemberStrings.save),
        ),
      ],
    );
  }
}
