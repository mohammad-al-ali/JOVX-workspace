import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/localization/jovx_partner_employees_strings.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../../account/presentation/pin_change_fields.dart';
import '../domain/partner_employees_repository.dart';

/// One switch per permission the server lets the partner give.
class PartnerPermissionSwitches extends StatelessWidget {
  const PartnerPermissionSwitches({super.key, required this.permissions, required this.selected, required this.onChanged});

  final List<PartnerEmployeePermission> permissions;
  final Set<String> selected;

  /// Null while a save runs or when nothing may change.
  final void Function(String key, bool on)? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(JovxPartnerEmployeesStrings.permissions, style: JovxTypography.h3.copyWith(color: JovxColors.evergreen)),
      const SizedBox(height: 4),
      Text(JovxPartnerEmployeesStrings.permissionsHelp, style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
      const SizedBox(height: 10),
      Material(
        color: JovxColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JovxRadii.lg),
          side: const BorderSide(color: JovxColors.lightGray),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (i, p) in permissions.indexed) ...[
              if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
              SwitchListTile(
                key: ValueKey('permission-${p.key}'),
                title: Text(p.name, style: JovxTypography.body.copyWith(fontWeight: FontWeight.w700)),
                subtitle: p.description.isEmpty
                    ? null
                    : Text(p.description, style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
                value: selected.contains(p.key),
                onChanged: onChanged == null ? null : (on) => onChanged!(p.key, on),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

/// The employee's new PIN, typed twice.
class PartnerEmployeePinFields extends StatelessWidget {
  const PartnerEmployeePinFields({super.key, required this.pin, required this.confirm, required this.enabled});

  final TextEditingController pin;
  final TextEditingController confirm;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PinField(
        key: const Key('employee-pin'),
        controller: pin,
        label: JovxPartnerEmployeesStrings.pin,
        enabled: enabled,
        validator: (value) => !JovxFieldRules.isPin(value)
            ? JovxPartnerEmployeesStrings.pinSixDigits
            : JovxFieldRules.isWeakPin(value)
            ? JovxFieldStrings.pinTooWeak
            : null,
      ),
      const SizedBox(height: 14),
      PinField(
        key: const Key('employee-pin-confirm'),
        controller: confirm,
        label: JovxPartnerEmployeesStrings.pinConfirm,
        enabled: enabled,
        validator: (value) => value == pin.text ? null : JovxPartnerEmployeesStrings.pinMismatch,
      ),
      const SizedBox(height: 6),
      Text(JovxPartnerEmployeesStrings.pinHelp, style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
    ],
  );
}

/// The refusal of the last attempt.
class PartnerEmployeeError extends StatelessWidget {
  const PartnerEmployeeError(this.text, {super.key});

  final String? text;

  @override
  Widget build(BuildContext context) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            text!,
            key: const Key('employee-error'),
            style: JovxTypography.body.copyWith(color: JovxColors.error, fontWeight: FontWeight.w700),
          ),
        );
}
