import 'package:flutter/material.dart';
import 'sensitive_account_route.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_security_strings.dart';

import '../domain/member_pin_repository.dart';
import 'change_pin_screen.dart';
import 'legal_document_screen.dart';
import 'account_deletion_screen.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_l10n.dart';

class AccountSecurityScreen extends StatelessWidget {
  final String identifier;

  /// Called after the PIN changed: the server ended the session, so this takes
  /// the member to sign-in.
  final Future<void> Function()? onPinChanged;
  final MemberPinRepository? pinRepository;

  /// A family member's screen: only his own PIN (`PUT /account/pin`); the
  /// legal pages, account deletion and the rest are the card holder's.
  final bool pinOnly;

  const AccountSecurityScreen({
    super.key,
    this.pinOnly = false,
    this.identifier = '',
    this.onPinChanged,
    this.pinRepository,
  });

  Future<void> _openLegal(BuildContext context, String type) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LegalDocumentScreen(privacy: type == 'privacy'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: jovxL10n.accountSecurityPrivacy),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: [
          Card(
            child: ListTile(
              key: const Key('security-change-pin'),
              leading: const Icon(Icons.lock_reset),
              title: Text(JovxSecurityStrings.changePinTitle),
              subtitle: Text(JovxSecurityStrings.changePinSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => pushSensitiveAccountPage<void>(
                context,
                ChangePinScreen(
                  identifier: identifier,
                  repository: pinRepository,
                  onPinChanged: onPinChanged,
                  allowRecovery: !pinOnly,
                ),
              ),
            ),
          ),
          if (!pinOnly) ...[
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.policy_outlined),
                  title: Text(jovxL10n.legalPrivacyPolicy),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openLegal(context, 'privacy'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: Text(jovxL10n.legalTerms),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openLegal(context, 'terms'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    jovxL10n.accountDeleteDataTitle,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => pushSensitiveAccountPage<void>(
                    context,
                    const AccountDeletionScreen(),
                  ),
                ),
              ],
            ),
          ),
          ],
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: EdgeInsets.all(JovxSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.security_outlined),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(JovxSecurityStrings.safetyNote),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
