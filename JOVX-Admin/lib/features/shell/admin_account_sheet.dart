import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../app_update/presentation/app_update_tile.dart';
import '../app_update/presentation/installed_version.dart';
import '../renewal_contact/presentation/renewal_contact_strings.dart';
import '../wallet_topup_contact/presentation/wallet_topup_contact_strings.dart';

/// What the staff member picked in the account sheet.
enum AdminAccountAction { logout, renewalContact, walletTopupContact, appUpdate }

abstract final class AdminAccountStrings {
  static const title = 'حسابي';
  static const accountId = 'معرّف الحساب';
  static const contactSettings = 'إعدادات التواصل';
  static const logout = 'تسجيل الخروج';
  static const logoutBody = 'ستحتاج إلى اسم المستخدم والرمز السري للدخول مرة أخرى.';
  static const copyId = 'نسخ معرّف الحساب';
  static const idCopied = 'نُسخ معرّف الحساب.';

  static String staff(String username) => 'مسؤول $username';
  static String focus(String label) => 'قسم المتابعة: $label';
  static String role(String role) => 'الصلاحية: ${roleArabic(role)}';
}

/// Opens the account sheet and returns the chosen action, or null when it is
/// dismissed. [showContactSettings] only hides the entries: the server decides
/// who may change the numbers.
Future<AdminAccountAction?> showAdminAccountSheet(
  BuildContext context, {
  required AdminIdentity identity,
  required bool showContactSettings,
  Future<String> Function() loadVersion = installedVersion,
}) {
  return showModalBottomSheet<AdminAccountAction>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => AdminAccountSheet(
      identity: identity,
      showContactSettings: showContactSettings,
      loadVersion: loadVersion,
    ),
  );
}

class AdminAccountSheet extends StatefulWidget {
  final AdminIdentity identity;
  final bool showContactSettings;
  final Future<String> Function() loadVersion;

  const AdminAccountSheet({
    super.key,
    required this.identity,
    required this.showContactSettings,
    required this.loadVersion,
  });

  @override
  State<AdminAccountSheet> createState() => _AdminAccountSheetState();
}

class _AdminAccountSheetState extends State<AdminAccountSheet> {
  void _pick(AdminAccountAction action) => Navigator.pop(context, action);

  @override
  Widget build(BuildContext context) {
    final identity = widget.identity;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AdminSpace.lg,
          0,
          AdminSpace.lg,
          AdminSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              AdminAccountStrings.title,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AdminSpace.sm),
            if (identity.username.isNotEmpty)
              Text(AdminAccountStrings.staff(identity.username)),
            if (identity.focus != null)
              Text(AdminAccountStrings.focus(identity.focus!.label)),
            Text(AdminAccountStrings.role(identity.role)),
            const SizedBox(height: AdminSpace.sm),
            _accountId(context, identity.userId),
            if (widget.showContactSettings) ...[
              const SizedBox(height: AdminSpace.lg),
              Text(
                AdminAccountStrings.contactSettings,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ListTile(
                key: const Key('account-renewal-contact'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.chat_outlined),
                title: const Text(RenewalContactStrings.title),
                subtitle: const Text(RenewalContactStrings.subtitle),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => _pick(AdminAccountAction.renewalContact),
              ),
              ListTile(
                key: const Key('account-wallet-topup-contact'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: const Text(WalletTopupContactStrings.title),
                subtitle: const Text(WalletTopupContactStrings.subtitle),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => _pick(AdminAccountAction.walletTopupContact),
              ),
            ],
            AppUpdateTile(
              leading: const Icon(Icons.system_update_outlined),
              version: widget.loadVersion,
              onTap: () => _pick(AdminAccountAction.appUpdate),
            ),
            const SizedBox(height: AdminSpace.md),
            OutlinedButton.icon(
              key: const Key('account-logout'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AdminPalette.danger,
              ),
              onPressed: () => _pick(AdminAccountAction.logout),
              icon: const Icon(Icons.logout),
              label: const Text(AdminAccountStrings.logout),
            ),
          ],
        ),
      ),
    );
  }

  /// Support asks for it now and then: small, and copied with one tap.
  Widget _accountId(BuildContext context, String id) => Container(
    padding: const EdgeInsetsDirectional.only(start: AdminSpace.sm),
    decoration: BoxDecoration(
      color: AdminPalette.softGray,
      borderRadius: BorderRadius.circular(AdminRadius.small),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AdminAccountStrings.accountId,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                id,
                textDirection: TextDirection.ltr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: AdminAccountStrings.copyId,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: id));
            if (context.mounted) {
              Navigator.pop(context);
              showAdminSnack(context, AdminAccountStrings.idCopied);
            }
          },
          icon: const Icon(Icons.copy_outlined, size: 20),
        ),
      ],
    ),
  );
}
