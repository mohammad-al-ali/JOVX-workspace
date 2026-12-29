import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../app_update/presentation/app_update_tile.dart';
import '../app_update/presentation/installed_version.dart';

/// What the staff member picked on the account page.
enum AdminAccountAction { logout, contactNumbers, appUpdate, records }

abstract final class AdminAccountStrings {
  static const title = 'حسابي';
  static const nameless = 'حساب الإدارة';
  static const followUp = 'المتابعة';
  static const records = 'السجلات';
  static const recordsNote = 'العمليات السابقة أسبوعًا بأسبوع';
  static const settings = 'الإعدادات';
  static const contactNumbers = 'أرقام التواصل';
  static const contactNumbersNote = 'تجديد العضوية وشحن المحافظ';
  static const logout = 'تسجيل الخروج';
  static const logoutBody = 'ستحتاج إلى اسم المستخدم والرمز السري للدخول مرة أخرى.';

  static String focus(String label) => 'قسم المتابعة: $label';
}

/// The staff member's own page, laid out like the member app's «حسابي»: a green
/// head with who is signed in, then titled cards of rows.
///
/// It stays open under whatever a row opens, so back returns to it.
/// [showContactSettings] only hides the entries: the server decides who may
/// change the numbers.
class AdminAccountScreen extends StatelessWidget {
  const AdminAccountScreen({
    super.key,
    required this.identity,
    required this.showContactSettings,
    required this.onAction,
    this.showRecords = true,
    this.loadVersion = installedVersion,
  });

  final AdminIdentity identity;
  final bool showContactSettings;
  final bool showRecords;
  final ValueChanged<AdminAccountAction> onAction;
  final Future<String> Function() loadVersion;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head(context),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AdminSpace.md,
              AdminSpace.md,
              AdminSpace.md,
              AdminSpace.lg,
            ),
            children: [
              if (showRecords) ...[
                const _SectionTitle(AdminAccountStrings.followUp),
                Card(
                  child: ListTile(
                    key: const Key('account-records'),
                    leading: const AdminAccountRowIcon(
                      Icons.receipt_long_outlined,
                    ),
                    title: const Text(AdminAccountStrings.records),
                    subtitle: const Text(AdminAccountStrings.recordsNote),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AdminPalette.emerald,
                    ),
                    onTap: () => onAction(AdminAccountAction.records),
                  ),
                ),
                const SizedBox(height: AdminSpace.md),
              ],
              const _SectionTitle(AdminAccountStrings.settings),
              Card(
                child: Column(
                  children: [
                    if (showContactSettings) ...[
                      ListTile(
                        key: const Key('account-contact-numbers'),
                        leading: const AdminAccountRowIcon(Icons.chat_outlined),
                        title: const Text(AdminAccountStrings.contactNumbers),
                        subtitle: const Text(
                          AdminAccountStrings.contactNumbersNote,
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AdminPalette.emerald,
                        ),
                        onTap: () => onAction(AdminAccountAction.contactNumbers),
                      ),
                      const Divider(height: 1),
                    ],
                    AppUpdateTile(
                      leading: const AdminAccountRowIcon(
                        Icons.system_update_outlined,
                      ),
                      version: loadVersion,
                      onTap: () => onAction(AdminAccountAction.appUpdate),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AdminSpace.md),
              OutlinedButton.icon(
                key: const Key('account-logout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminPalette.danger,
                  side: BorderSide(
                    color: AdminPalette.danger.withValues(alpha: .45),
                  ),
                ),
                onPressed: () => onAction(AdminAccountAction.logout),
                icon: const Icon(Icons.logout),
                label: const Text(AdminAccountStrings.logout),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _head(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: AdminBrandPanel(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AdminRadius.hero),
      ),
      padding: EdgeInsets.fromLTRB(
        AdminSpace.sm,
        MediaQuery.paddingOf(context).top + AdminSpace.xxs,
        AdminSpace.sm,
        AdminSpace.md,
      ),
      child: Column(
        children: [
          const Row(
            children: [
              BackButton(color: AdminPalette.surface),
              Expanded(
                child: Text(
                  AdminAccountStrings.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AdminPalette.surface,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: AdminSpace.xs),
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AdminPalette.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AdminPalette.gold, width: 2),
            ),
            child: const Icon(
              Icons.person,
              size: 32,
              color: AdminPalette.forest,
            ),
          ),
          const SizedBox(height: AdminSpace.xs),
          Text(
            identity.username.isEmpty
                ? AdminAccountStrings.nameless
                : identity.username,
            style: const TextStyle(
              color: AdminPalette.surface,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            roleArabic(identity.role),
            style: const TextStyle(
              color: AdminPalette.gold,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (identity.focus != null)
            Text(
              AdminAccountStrings.focus(identity.focus!.label),
              style: const TextStyle(color: AdminPalette.mint, fontSize: 12),
            ),
        ],
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AdminSpace.xs),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

class AdminAccountRowIcon extends StatelessWidget {
  const AdminAccountRowIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AdminPalette.greenSoft,
      borderRadius: BorderRadius.circular(AdminRadius.small),
    ),
    child: Icon(icon, color: AdminPalette.forest, size: 19),
  );
}
