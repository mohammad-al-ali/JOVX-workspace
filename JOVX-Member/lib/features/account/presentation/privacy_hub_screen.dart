import 'package:flutter/material.dart';
import '../../../core/design/jovx_colors.dart';

import 'legal_document_screen.dart';
import 'account_deletion_screen.dart';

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
      appBar: AppBar(
        title: const Text('الخصوصية والحساب'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.policy_outlined),
                  title: const Text('سياسة الخصوصية'),
                  subtitle: const Text(
                    'كيف تستخدم JOVX بيانات الحساب والعضوية.',
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const LegalDocumentScreen(privacy: true))),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: const Text('الشروط والأحكام'),
                  subtitle: const Text(
                    'شروط استخدام العضوية والخصومات والمتجر.',
                  ),
                  trailing: const Icon(Icons.chevron_left),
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
                  'حذف الحساب والبيانات',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'إنشاء طلب حذف ومتابعته أو إلغاؤه قبل بدء المعالجة.',
                ),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const AccountDeletionScreen(),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

}
