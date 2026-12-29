import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_employees_strings.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_sheet.dart';
import '../../../core/widgets/jovx_snack.dart';
import 'partner_employee_fields.dart';
import 'partner_employees_controller.dart';
import 'partner_employees_screen.dart';

/// One employee: their permissions, a new PIN, and stopping or reactivating them.
class PartnerEmployeeScreen extends StatefulWidget {
  const PartnerEmployeeScreen({super.key, required this.controller, required this.employeeId});

  final PartnerEmployeesController controller;
  final String employeeId;

  @override
  State<PartnerEmployeeScreen> createState() => _PartnerEmployeeScreenState();
}

class _PartnerEmployeeScreenState extends State<PartnerEmployeeScreen> {
  late Set<String> _selected = {...?widget.controller.byId(widget.employeeId)?.permissions};
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() change, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await change();
      if (mounted) showJovxSnack(context, done);
    } catch (error) {
      if (mounted) setState(() => _error = partnerEmployeesErrorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _savePermissions() => _run(() async {
    await widget.controller.setPermissions(widget.employeeId, _selected);
    // What the server kept, not what was sent.
    final stored = widget.controller.byId(widget.employeeId);
    if (mounted && stored != null && !widget.controller.team.failed) setState(() => _selected = {...stored.permissions});
  }, JovxPartnerEmployeesStrings.permissionsSaved);

  Future<void> _setActive(bool active) async {
    final sure = await showJovxConfirm(
      context,
      title: active ? JovxPartnerEmployeesStrings.reactivate : JovxPartnerEmployeesStrings.stop,
      body: active ? JovxPartnerEmployeesStrings.reactivateBody : JovxPartnerEmployeesStrings.stopBody,
      confirmText: active ? JovxPartnerEmployeesStrings.reactivateConfirm : JovxPartnerEmployeesStrings.stopConfirm,
      icon: active ? Icons.person_outline_rounded : Icons.person_off_outlined,
      destructive: !active,
    );
    if (!sure || !mounted) return;
    await _run(
      () => widget.controller.setActive(widget.employeeId, active: active),
      active ? JovxPartnerEmployeesStrings.reactivateDone : JovxPartnerEmployeesStrings.stopDone,
    );
  }

  Future<void> _changePin() async {
    final changed = await showJovxSheet<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: jovxTextDirection,
        child: _PinSheet(onSave: (pin) => widget.controller.changePin(widget.employeeId, pin)),
      ),
    );
    if (changed == true && mounted) showJovxSnack(context, JovxPartnerEmployeesStrings.pinChanged);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: jovxTextDirection,
    child: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final employee = widget.controller.byId(widget.employeeId);
        if (employee == null) {
          return Scaffold(
            appBar: JovxMemberBar(title: JovxPartnerEmployeesStrings.title, showBack: true),
            body: Center(child: Text(JovxPartnerEmployeesStrings.errors['EMPLOYEE_NOT_FOUND']!)),
          );
        }
        final changed = !setEquals(_selected, employee.permissions);
        return Scaffold(
          backgroundColor: JovxColors.softWhite,
          appBar: JovxMemberBar(title: employee.name, showBack: true),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        employee.phone,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.end,
                        style: JovxTypography.body.copyWith(color: JovxColors.gray),
                      ),
                    ),
                    partnerEmployeeStatusPill(employee),
                  ],
                ),
                if (employee.stoppedByAdministration) ...[
                  const SizedBox(height: 10),
                  Text(
                    JovxPartnerEmployeesStrings.administrationNote(employee.administrationReason),
                    key: const Key('employee-administration-note'),
                    style: JovxTypography.body.copyWith(color: JovxColors.error),
                  ),
                ],
                const SizedBox(height: 20),
                PartnerPermissionSwitches(
                  permissions: widget.controller.team.value!.permissions,
                  selected: _selected,
                  onChanged: _busy ? null : (key, on) => setState(() => on ? _selected.add(key) : _selected.remove(key)),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  key: const Key('employee-change-pin'),
                  onPressed: _busy ? null : _changePin,
                  icon: const Icon(Icons.password_rounded),
                  label: Text(JovxPartnerEmployeesStrings.changePin),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                ),
                if (!employee.stoppedByAdministration) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const Key('employee-toggle-active'),
                    onPressed: _busy ? null : () => _setActive(!employee.active),
                    icon: Icon(employee.active ? Icons.block_rounded : Icons.check_circle_outline_rounded),
                    label: Text(employee.active ? JovxPartnerEmployeesStrings.stop : JovxPartnerEmployeesStrings.reactivate),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: employee.active ? JovxColors.error : JovxColors.success,
                    ),
                  ),
                ],
              ],
            ),
          ),
          bottomNavigationBar: !changed && _error == null
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PartnerEmployeeError(_error),
                      if (changed)
                        FilledButton(
                          key: const Key('employee-save-permissions'),
                          onPressed: _busy ? null : _savePermissions,
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                          child: _busy
                              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(JovxPartnerEmployeesStrings.savePermissions),
                        ),
                    ],
                  ),
                ),
        );
      },
    ),
  );
}

class _PinSheet extends StatefulWidget {
  const _PinSheet({required this.onSave});

  final Future<void> Function(String pin) onSave;

  @override
  State<_PinSheet> createState() => _PinSheetState();
}

class _PinSheetState extends State<_PinSheet> {
  final _form = GlobalKey<FormState>();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(_pin.text);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = partnerEmployeesErrorText(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(JovxPartnerEmployeesStrings.changePin, style: JovxTypography.h3.copyWith(color: JovxColors.evergreen)),
          const SizedBox(height: 4),
          Text(JovxPartnerEmployeesStrings.changePinHelp, style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
          const SizedBox(height: 16),
          PartnerEmployeePinFields(pin: _pin, confirm: _confirm, enabled: !_busy),
          const SizedBox(height: 16),
          PartnerEmployeeError(_error),
          FilledButton(
            key: const Key('employee-pin-save'),
            onPressed: _busy ? null : _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(JovxPartnerEmployeesStrings.changePin),
          ),
        ],
      ),
    ),
  );
}
