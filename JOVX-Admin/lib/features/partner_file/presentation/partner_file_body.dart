import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_form_section.dart';
import '../../partners_list/domain/partners_list.dart';
import '../domain/partner_file.dart';
import 'partner_employees_section.dart';
import 'partner_file_controller.dart';
import 'partner_file_sections.dart';
import 'partner_file_strings.dart';

/// What the administrator may do from a partner's file. The page decides how;
/// the body only offers each action where it makes sense.
class PartnerFileActions {
  const PartnerFileActions({
    required this.activate,
    required this.reactivate,
    required this.editContactPhone,
    required this.editDiscount,
    required this.editTier,
    required this.manageStore,
    required this.sendMessage,
    required this.resetPin,
    required this.suspend,
    required this.terminate,
    required this.stopEmployee,
    required this.liftEmployee,
    this.openWallet,
  });

  final VoidCallback activate;
  final VoidCallback reactivate;
  final VoidCallback editContactPhone;
  final VoidCallback editDiscount;
  final VoidCallback editTier;
  final ValueChanged<PartnerStore> manageStore;
  final VoidCallback sendMessage;
  final VoidCallback resetPin;
  final VoidCallback suspend;
  final VoidCallback terminate;
  final ValueChanged<PartnerEmployee> stopEmployee;
  final ValueChanged<PartnerEmployee> liftEmployee;

  /// Null when the page was given no wallet to open.
  final VoidCallback? openWallet;
}

/// The cards of a partner's file, top to bottom: who it is, what stands in its
/// way, its account, its terms, its stores, its wallet, its employees, and the
/// actions on the account.
class PartnerFileBody extends StatelessWidget {
  const PartnerFileBody({
    super.key,
    required this.file,
    required this.controller,
    required this.tierText,
    required this.actions,
  });

  final PartnerFile file;
  final PartnerFileController controller;

  /// The tier with when it ends, already worded.
  final String tierText;
  final PartnerFileActions actions;

  @override
  Widget build(BuildContext context) {
    final busy = controller.busy;
    final open = file.status != PartnerStatus.terminated;
    const gap = SizedBox(height: AdminSpace.sm);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AdminSpace.md),
      children: [
        if (busy || controller.loading) const LinearProgressIndicator(),
        PartnerFileHeader(file: file),
        PartnerStateBanner(
          file: file,
          busy: busy,
          onActivate: actions.activate,
          onReactivate: actions.reactivate,
        ),
        gap,
        AdminFormSection(
          icon: Icons.person_outline,
          title: PartnerFileStrings.accountSection,
          children: [
            if (file.ownerName.isNotEmpty) AdminFactRow(PartnerFileStrings.owner, file.ownerName),
            if (file.phone.isNotEmpty)
              AdminFactRow(PartnerFileStrings.loginPhone, file.phone, ltr: true),
            AdminFactRow(
              PartnerFileStrings.contactPhone,
              file.contactPhone ?? PartnerFileStrings.none,
              key: const Key('partner-file-contact-phone'),
              ltr: file.contactPhone != null,
            ),
            AdminLinkRow(
              key: const Key('partner-edit-contact-phone'),
              icon: Icons.chat_outlined,
              label: PartnerFileStrings.editContactPhone,
              onTap: actions.editContactPhone,
            ),
            if (file.status == PartnerStatus.active)
              AdminLinkRow(
                key: const Key('partner-send-message'),
                icon: Icons.mark_chat_unread_outlined,
                label: PartnerFileStrings.sendMessage,
                note: PartnerFileStrings.sendMessageNote,
                onTap: busy ? null : actions.sendMessage,
              ),
          ],
        ),
        gap,
        AdminFormSection(
          icon: Icons.handshake_outlined,
          title: PartnerFileStrings.termsSection,
          children: [
            AdminFactRow(
              PartnerFileStrings.discount,
              file.discountPercent == null
                  ? PartnerFileStrings.none
                  : partnerPercentText(file.discountPercent!),
              key: const Key('partner-file-discount'),
            ),
            if (file.pointsPercent != null)
              AdminFactRow(PartnerFileStrings.points, partnerPercentText(file.pointsPercent!)),
            AdminFactRow(PartnerFileStrings.tier, tierText),
            if (open) ...[
              AdminLinkRow(
                key: const Key('partner-edit-discount'),
                icon: Icons.percent,
                label: PartnerFileStrings.editDiscount,
                onTap: busy ? null : actions.editDiscount,
              ),
              AdminLinkRow(
                key: const Key('partner-edit-tier'),
                icon: Icons.workspace_premium_outlined,
                label: PartnerFileStrings.editTier,
                onTap: actions.editTier,
              ),
            ],
          ],
        ),
        gap,
        PartnerStoresSection(stores: file.stores, onManage: actions.manageStore),
        if (actions.openWallet != null) ...[
          gap,
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AdminSpace.md),
              child: AdminLinkRow(
                key: const Key('partner-open-wallet'),
                icon: Icons.account_balance_wallet_outlined,
                label: PartnerFileStrings.wallet,
                note: PartnerFileStrings.walletNote,
                onTap: actions.openWallet,
              ),
            ),
          ),
        ],
        gap,
        PartnerEmployeesSection(
          employees: controller.employees,
          loading: controller.employeesLoading,
          failure: controller.employeesFailure,
          busy: busy,
          onLoad: controller.loadEmployees,
          onStop: actions.stopEmployee,
          onLift: actions.liftEmployee,
        ),
        if (open) ...[
          gap,
          AdminFormSection(
            icon: Icons.admin_panel_settings_outlined,
            title: PartnerFileStrings.actionsSection,
            children: [
              AdminLinkRow(
                key: const Key('partner-reset-pin'),
                icon: Icons.password_outlined,
                label: PartnerFileStrings.resetPin,
                note: PartnerFileStrings.resetPinNote,
                onTap: busy ? null : actions.resetPin,
              ),
              if (file.status == PartnerStatus.active)
                AdminLinkRow(
                  key: const Key('partner-suspend'),
                  icon: Icons.pause_circle_outline,
                  label: PartnerFileStrings.suspend,
                  note: PartnerFileStrings.suspendNote,
                  danger: true,
                  onTap: busy ? null : actions.suspend,
                ),
              AdminLinkRow(
                key: const Key('partner-terminate'),
                icon: Icons.block_outlined,
                label: PartnerFileStrings.terminate,
                note: PartnerFileStrings.terminateNote,
                danger: true,
                onTap: busy ? null : actions.terminate,
              ),
            ],
          ),
        ],
      ],
    );
  }
}
