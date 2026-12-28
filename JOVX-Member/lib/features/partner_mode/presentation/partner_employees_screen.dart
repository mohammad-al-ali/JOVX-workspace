import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_employees_strings.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/partner_employees_repository.dart';
import 'partner_employee_form_screen.dart';
import 'partner_employee_screen.dart';
import 'partner_employees_controller.dart';
import 'partner_home_controller.dart';

/// «الموظفون والصلاحيات»: the partner's employees, and the way to add one or change what each may do.
class PartnerEmployeesScreen extends StatelessWidget {
  const PartnerEmployeesScreen({super.key, required this.controller});

  final PartnerEmployeesController controller;

  Future<void> _open(BuildContext context, Widget page) async {
    final message = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => page));
    if (message != null && context.mounted) showJovxSnack(context, message);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: jovxTextDirection,
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final team = controller.team;
        final value = team.value;
        final canAdd = value != null && value.stores.isNotEmpty;
        return Scaffold(
          backgroundColor: JovxColors.softWhite,
          appBar: JovxMemberBar(title: JovxPartnerEmployeesStrings.title, showBack: true),
          body: RefreshIndicator(
            onRefresh: controller.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (team.failure case final failure?) ...[
                  JovxErrorState(message: _failureText(failure), onRetry: controller.load),
                  const SizedBox(height: 12),
                ],
                if (value == null && team.loading)
                  const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
                if (value != null) ...[
                  if (value.stores.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        JovxPartnerEmployeesStrings.noActiveStore,
                        key: const Key('employees-no-store'),
                        style: JovxTypography.body.copyWith(color: JovxColors.warning),
                      ),
                    ),
                  if (value.employees.isEmpty)
                    JovxEmptyState(
                      icon: Icons.group_outlined,
                      title: JovxPartnerEmployeesStrings.empty,
                      subtitle: JovxPartnerEmployeesStrings.emptySubtitle,
                    ),
                  for (final e in value.employees) ...[
                    _EmployeeTile(
                      employee: e,
                      onTap: () => _open(context, PartnerEmployeeScreen(controller: controller, employeeId: e.id)),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ),
          ),
          bottomNavigationBar: value == null
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    key: const Key('employee-add'),
                    onPressed: canAdd ? () => _open(context, PartnerEmployeeFormScreen(controller: controller, team: value)) : null,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(JovxPartnerEmployeesStrings.add),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  ),
                ),
        );
      },
    ),
  );
}

String _failureText(PartnerHomeFailure failure) => switch (failure) {
  PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
  PartnerHomeFailure.forbidden => JovxPartnerHomeStrings.forbidden,
  PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
  _ => JovxPartnerHomeStrings.loadFailed,
};

/// Active, stopped by the partner, or stopped by the administration.
JovxStatusPill partnerEmployeeStatusPill(PartnerEmployee e) => JovxStatusPill(
  label: e.stoppedByAdministration
      ? JovxPartnerEmployeesStrings.stoppedByAdministration
      : e.active
      ? JovxPartnerEmployeesStrings.active
      : JovxPartnerEmployeesStrings.stopped,
  kind: e.stoppedByAdministration
      ? JovxStatusKind.danger
      : e.active
      ? JovxStatusKind.success
      : JovxStatusKind.warning,
);

class _EmployeeTile extends StatelessWidget {
  const _EmployeeTile({required this.employee, required this.onTap});

  final PartnerEmployee employee;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: JovxColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      side: const BorderSide(color: JovxColors.lightGray),
    ),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      key: ValueKey('employee-${employee.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      leading: const CircleAvatar(
        backgroundColor: JovxColors.mintSoft,
        child: Icon(Icons.person_outline_rounded, color: JovxColors.evergreen),
      ),
      title: Text(employee.name, style: JovxTypography.body.copyWith(fontWeight: FontWeight.w700)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(employee.phone, textDirection: TextDirection.ltr, style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
          Text(
            JovxPartnerEmployeesStrings.permissionCount(employee.permissions.length),
            style: JovxTypography.caption.copyWith(color: JovxColors.gray),
          ),
        ],
      ),
      trailing: partnerEmployeeStatusPill(employee),
      onTap: onTap,
    ),
  );
}
