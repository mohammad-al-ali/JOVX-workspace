import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../renewal_contact/presentation/renewal_contact_strings.dart';
import '../wallet_topup_contact/presentation/wallet_topup_contact_strings.dart';

/// What the staff member picked in the account sheet.
enum AdminAccountAction { logout, renewalContact, walletTopupContact }

abstract final class AdminAccountStrings {
  static const title = 'حسابي';
  static const accountId = 'معرّف الحساب';
  static const contactSettings = 'إعدادات التواصل';
  static const logout = 'تسجيل الخروج';

  static String staff(String username) => 'مسؤول $username';
  static String focus(String label) => 'قسم المتابعة: $label';
  static String role(String role) => 'الصلاحية: ${roleArabic(role)}';
  static String version(String version) => 'الإصدار $version';
}

/// The installed version as the store shows it, for example `0.12.101 (222)`.
Future<String> installedAdminVersion() async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
}

/// Opens the account sheet and returns the chosen action, or null when it is
/// dismissed. [showContactSettings] only hides the entries: the server decides
/// who may change the numbers.
Future<AdminAccountAction?> showAdminAccountSheet(
  BuildContext context, {
  required AdminIdentity identity,
  required bool showContactSettings,
  Future<String> Function() loadVersion = installedAdminVersion,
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
  late final Future<String> version = widget.loadVersion();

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
            const SizedBox(height: AdminSpace.xs),
            const Text(AdminAccountStrings.accountId),
            SelectableText(identity.userId, textDirection: TextDirection.ltr),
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
            const SizedBox(height: AdminSpace.lg),
            OutlinedButton.icon(
              key: const Key('account-logout'),
              onPressed: () => _pick(AdminAccountAction.logout),
              icon: const Icon(Icons.logout),
              label: const Text(AdminAccountStrings.logout),
            ),
            FutureBuilder<String>(
              future: version,
              builder: (context, snapshot) {
                final value = snapshot.data;
                if (value == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: AdminSpace.md),
                  child: Text(
                    AdminAccountStrings.version(value),
                    key: const Key('account-version'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminPalette.muted,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
