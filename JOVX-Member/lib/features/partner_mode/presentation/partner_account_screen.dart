import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_employees_strings.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import 'partner_home_controller.dart';

/// The partner's account page: who is signed in, the owner's way into «متجري», and sign-out.
class PartnerAccountScreen extends StatelessWidget {
  const PartnerAccountScreen({super.key, required this.controller, required this.onSignOut, required this.signingOut, this.onOpenStore, this.onOpenStats, this.onOpenContactPhone, this.onOpenRatings, this.onOpenEmployees, this.onChangePin, this.onOpenSupport, this.languageTile});

  final PartnerHomeController controller;
  final VoidCallback onSignOut;
  final bool signingOut;

  /// Opens «متجري»; shown to the owner only (the server refuses others).
  final VoidCallback? onOpenStore;
  final VoidCallback? onOpenStats;

  /// The contact phone members open on WhatsApp; the owner only (the server refuses others).
  final VoidCallback? onOpenContactPhone;
  final VoidCallback? onOpenRatings;

  /// Employees and permissions; the owner only (the server refuses others).
  final VoidCallback? onOpenEmployees;

  /// The owner's own PIN, and his conversations with administration; the owner only
  /// (the server refuses others: an employee's PIN is the owner's to change).
  final VoidCallback? onChangePin;
  final VoidCallback? onOpenSupport;

  /// The language row, when the app has a language to change.
  final Widget? languageTile;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: JovxMemberBar(title: JovxPartnerHomeStrings.accountTitle),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final header = controller.header.value;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(JovxRadii.lg),
                border: Border.all(color: JovxColors.lightGray),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(color: JovxColors.mintSoft, shape: BoxShape.circle),
                    child: const Icon(Icons.storefront_rounded, color: JovxColors.evergreen),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(header?.partnerName ?? '', style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 18)),
                        if (header != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            header.storeName.isEmpty ? JovxPartnerHomeStrings.defaultStore : header.storeName,
                            style: JovxTypography.body.copyWith(color: JovxColors.gray, fontSize: 13),
                          ),
                          Text(
                            header.owner ? JovxPartnerHomeStrings.roleOwner : JovxPartnerHomeStrings.roleEmployee,
                            style: JovxTypography.caption.copyWith(color: JovxColors.emerald, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (onOpenStore != null && (header?.owner ?? false)) ...[
              const SizedBox(height: 12),
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(JovxRadii.lg),
                  side: const BorderSide(color: JovxColors.lightGray),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  key: const Key('partner-open-store'),
                  leading: const Icon(Icons.store_mall_directory_outlined, color: JovxColors.emerald),
                  title: Text(JovxPartnerStoreStrings.accountEntry),
                  subtitle: Text(JovxPartnerStoreStrings.accountEntrySubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenStore,
                ),
              ),
            ],
            if (onOpenStats != null) ...[
              const SizedBox(height: 12),
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(JovxRadii.lg),
                  side: const BorderSide(color: JovxColors.lightGray),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  key: const Key('partner-open-stats'),
                  leading: const Icon(Icons.bar_chart_rounded, color: JovxColors.emerald),
                  title: Text(JovxPartnerHomeStrings.statsTitle),
                  subtitle: Text(JovxPartnerHomeStrings.statsEntrySubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenStats,
                ),
              ),
            ],
            if (onOpenEmployees != null && (header?.owner ?? false)) ...[
              const SizedBox(height: 12),
              _Entry(key: const Key('partner-open-employees'), icon: Icons.group_outlined, title: JovxPartnerEmployeesStrings.title, subtitle: JovxPartnerEmployeesStrings.entrySubtitle, onTap: onOpenEmployees),
            ],
            if (onOpenContactPhone != null && (header?.owner ?? false)) ...[
              const SizedBox(height: 12),
              _Entry(key: const Key('partner-open-contact-phone'), icon: Icons.chat_outlined, title: JovxPartnerHomeStrings.contactPhoneEntry, subtitle: JovxPartnerHomeStrings.contactPhoneEntrySubtitle, onTap: onOpenContactPhone),
            ],
            if (onOpenRatings != null) ...[
              const SizedBox(height: 12),
              _Entry(key: const Key('partner-open-ratings'), icon: Icons.star_outline_rounded, title: JovxPartnerHomeStrings.ratingsEntry, subtitle: JovxPartnerHomeStrings.ratingsEntrySubtitle, onTap: onOpenRatings),
            ],
            if (onChangePin != null && (header?.owner ?? false)) ...[
              const SizedBox(height: 12),
              _Entry(key: const Key('partner-change-pin'), icon: Icons.lock_reset_rounded, title: JovxPartnerHomeStrings.pinEntry, subtitle: JovxPartnerHomeStrings.pinEntrySubtitle, onTap: onChangePin),
            ],
            if (onOpenSupport != null && (header?.owner ?? false)) ...[
              const SizedBox(height: 12),
              _Entry(key: const Key('partner-open-support'), icon: Icons.support_agent_rounded, title: JovxPartnerHomeStrings.supportEntry, subtitle: JovxPartnerHomeStrings.supportEntrySubtitle, onTap: onOpenSupport),
            ],
            if (languageTile != null) ...[
              const SizedBox(height: 12),
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(JovxRadii.lg),
                  side: const BorderSide(color: JovxColors.lightGray),
                ),
                clipBehavior: Clip.antiAlias,
                child: languageTile,
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('partner-sign-out'),
              onPressed: signingOut ? null : onSignOut,
              icon: signingOut
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.logout_rounded),
              label: Text(JovxPartnerHomeStrings.signOut),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: JovxColors.error),
            ),
          ],
        );
      },
    ),
  );
}

class _Entry extends StatelessWidget {
  const _Entry({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      side: const BorderSide(color: JovxColors.lightGray),
    ),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: Icon(icon, color: JovxColors.emerald),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}
