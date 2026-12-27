import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_form_section.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_file.dart';
import 'partner_file_strings.dart';

/// The partner's employees, read only when asked for.
class PartnerEmployeesSection extends StatelessWidget {
  const PartnerEmployeesSection({
    super.key,
    required this.employees,
    required this.loading,
    required this.failure,
    required this.busy,
    required this.onLoad,
    required this.onStop,
    required this.onLift,
  });

  /// Null until the section was opened.
  final List<PartnerEmployee>? employees;
  final bool loading;
  final PartnerFileFailure? failure;
  final bool busy;
  final VoidCallback onLoad;
  final ValueChanged<PartnerEmployee> onStop;
  final ValueChanged<PartnerEmployee> onLift;

  @override
  Widget build(BuildContext context) {
    final rows = employees;
    return AdminFormSection(
      icon: Icons.groups_outlined,
      title: PartnerFileStrings.employeesSection,
      children: [
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AdminSpace.sm),
            child: LinearProgressIndicator(),
          )
        else if (failure != null) ...[
          Text(PartnerFileStrings.loadFailure(failure!)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(onPressed: onLoad, child: const Text(PartnerFileStrings.retry)),
          ),
        ] else if (rows == null)
          AdminLinkRow(
            key: const Key('partner-show-employees'),
            icon: Icons.badge_outlined,
            label: PartnerFileStrings.showEmployees,
            onTap: onLoad,
          )
        else if (rows.isEmpty)
          const Text(PartnerFileStrings.noEmployees, style: TextStyle(color: AdminPalette.muted))
        else ...[
          Text(PartnerFileStrings.employeesNote, style: Theme.of(context).textTheme.bodySmall),
          for (final employee in rows)
            _EmployeeRow(
              employee: employee,
              busy: busy,
              onStop: () => onStop(employee),
              onLift: () => onLift(employee),
            ),
        ],
      ],
    );
  }
}

class _EmployeeRow extends StatelessWidget {
  const _EmployeeRow({
    required this.employee,
    required this.busy,
    required this.onStop,
    required this.onLift,
  });

  final PartnerEmployee employee;
  final bool busy;
  final VoidCallback onStop;
  final VoidCallback onLift;

  @override
  Widget build(BuildContext context) {
    final byAdmin = employee.suspendedByAdministration;
    return Padding(
      padding: const EdgeInsets.only(top: AdminSpace.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(employee.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                if (employee.phone.isNotEmpty)
                  Text(
                    employee.phone,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                const SizedBox(height: AdminSpace.xxs),
                AdminStatusChip(
                  employee.active ? 'active' : (byAdmin ? 'blocked' : 'suspended'),
                  label: employee.active
                      ? PartnerFileStrings.employeeActive
                      : (byAdmin
                            ? PartnerFileStrings.employeeStoppedByAdmin
                            : PartnerFileStrings.employeeStopped),
                ),
                if (byAdmin && employee.administrationReason.isNotEmpty)
                  Text(
                    PartnerFileStrings.reason(employee.administrationReason),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          if (byAdmin)
            TextButton(
              onPressed: busy ? null : onLift,
              child: const Text(PartnerFileStrings.liftEmployee),
            )
          else if (employee.active)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AdminPalette.danger),
              onPressed: busy ? null : onStop,
              child: const Text(PartnerFileStrings.stopEmployee),
            ),
        ],
      ),
    );
  }
}
