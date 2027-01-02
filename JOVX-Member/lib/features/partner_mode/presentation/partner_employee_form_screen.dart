import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/localization/jovx_l10n.dart';
import '../../../core/validation/jovx_field_rules.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_employees_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../../../core/utils/jovx_phone_input.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../domain/partner_employees_repository.dart';
import 'partner_employee_fields.dart';
import 'partner_employees_controller.dart';

/// Adds an employee: name, sign-in phone, PIN and permissions. Pops with the message to show once it is added.
class PartnerEmployeeFormScreen extends StatefulWidget {
  const PartnerEmployeeFormScreen({super.key, required this.controller, required this.team});

  final PartnerEmployeesController controller;
  final PartnerTeam team;

  @override
  State<PartnerEmployeeFormScreen> createState() => _PartnerEmployeeFormScreenState();
}

class _PartnerEmployeeFormScreenState extends State<PartnerEmployeeFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  final _permissions = <String>{};

  /// A partner has one store for now, so there is usually nothing to choose.
  late final _stores = <String>{
    if (widget.team.stores.length == 1) widget.team.stores.single.id,
  };
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _pin, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final valid = _form.currentState!.validate();
    setState(() => _error = _stores.isEmpty ? JovxPartnerEmployeesStrings.storeRequired : null);
    if (!valid || _stores.isEmpty) return;
    setState(() => _busy = true);
    try {
      await widget.controller.create(
        NewPartnerEmployee(
          name: _name.text,
          phone: _phone.text,
          pin: _pin.text,
          storeIds: _stores,
          permissions: _permissions,
        ),
      );
      if (mounted) Navigator.pop(context, JovxPartnerEmployeesStrings.created);
    } catch (error) {
      if (!mounted) return;
      final lost = error is JovxApiException && error.code.startsWith('NETWORK');
      setState(() {
        _busy = false;
        _error = lost ? JovxPartnerEmployeesStrings.createUnknown : partnerEmployeesErrorText(error);
      });
    }
  }

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? JovxPartnerEmployeesStrings.required : null;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: jovxTextDirection,
    child: PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: JovxColors.softWhite,
        appBar: JovxMemberBar(title: JovxPartnerEmployeesStrings.add, showBack: true),
        body: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('employee-name'),
                  controller: _name,
                  enabled: !_busy,
                  maxLength: 200,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: JovxPartnerEmployeesStrings.name,
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('employee-phone'),
                  controller: _phone,
                  enabled: !_busy,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [jovxPhoneInput],
                  decoration: InputDecoration(
                    labelText: JovxPartnerEmployeesStrings.phone,
                    helperText: JovxPartnerEmployeesStrings.phoneHelp,
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      _required(value) ?? (JovxFieldRules.isPhone(value!) ? null : JovxFieldStrings.phoneInvalid),
                ),
                const SizedBox(height: 14),
                PartnerEmployeePinFields(pin: _pin, confirm: _confirm, enabled: !_busy),
                if (widget.team.stores.length > 1) ...[
                  const SizedBox(height: 20),
                  Text(JovxPartnerEmployeesStrings.stores, style: JovxTypography.h3.copyWith(color: JovxColors.evergreen)),
                  for (final s in widget.team.stores)
                    CheckboxListTile(
                      key: ValueKey('employee-store-${s.id}'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.name),
                      value: _stores.contains(s.id),
                      onChanged: _busy ? null : (on) => setState(() => on! ? _stores.add(s.id) : _stores.remove(s.id)),
                    ),
                ],
                const SizedBox(height: 20),
                PartnerPermissionSwitches(
                  permissions: widget.team.permissions,
                  selected: _permissions,
                  onChanged: _busy
                      ? null
                      : (key, on) => setState(() => on ? _permissions.add(key) : _permissions.remove(key)),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PartnerEmployeeError(_error),
              FilledButton(
                key: const Key('employee-save'),
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: _busy
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(JovxPartnerEmployeesStrings.add),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
