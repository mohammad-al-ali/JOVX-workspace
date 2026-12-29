import 'package:flutter/material.dart';
import 'sensitive_account_route.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/design/jovx_colors.dart';

import 'legal_document_screen.dart';
import 'account_deletion_screen.dart';
import '../../../core/localization/jovx_l10n.dart';

class PrivacyHubScreen extends StatelessWidget {
  final bool allowAccountDeletion;

  const PrivacyHubScreen({
    super.key,
    this.allowAccountDeletion = true,
  });

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: jovxL10n.privacyHubTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.policy_outlined),
                  title: Text(jovxL10n.legalPrivacyPolicy),
                  subtitle: Text(
                    jovxL10n.privacyHubPolicyHint,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const LegalDocumentScreen(privacy: true))),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: Text(jovxL10n.legalTerms),
                  subtitle: Text(
                    jovxL10n.privacyHubTermsHint,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const LegalDocumentScreen(privacy: false))),
                ),
              ],
            ),
          ),
          if (allowAccountDeletion) ...[
            const SizedBox(height: 18),
            Card(
              child: ListTile(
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
                subtitle: Text(
                  jovxL10n.privacyHubDeleteHint,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => pushSensitiveAccountPage<void>(
                  context,
                  const AccountDeletionScreen(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

}
