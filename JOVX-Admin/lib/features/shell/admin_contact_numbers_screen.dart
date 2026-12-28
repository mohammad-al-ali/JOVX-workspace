import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import '../renewal_contact/presentation/renewal_contact_screen.dart';
import '../renewal_contact/presentation/renewal_contact_strings.dart';
import '../wallet_topup_contact/presentation/wallet_topup_contact_screen.dart';
import '../wallet_topup_contact/presentation/wallet_topup_contact_strings.dart';
import 'admin_account_screen.dart';

/// Every number the apps send WhatsApp messages to, one row each. A new kind
/// of number is one more row here, not another entry on the account page.
class AdminContactNumbersScreen extends StatelessWidget {
  const AdminContactNumbersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget row({
      required Key key,
      required IconData icon,
      required String title,
      required String note,
      required Widget page,
    }) => ListTile(
      key: key,
      leading: AdminAccountRowIcon(icon),
      title: Text(title),
      subtitle: Text(note),
      trailing: const Icon(Icons.chevron_right, color: AdminPalette.emerald),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => page)),
    );

    return Scaffold(
      appBar: AppBar(title: const Text(AdminAccountStrings.contactNumbers)),
      body: ListView(
        padding: const EdgeInsets.all(AdminSpace.md),
        children: [
          Card(
            child: Column(
              children: [
                row(
                  key: const Key('account-renewal-contact'),
                  icon: Icons.chat_outlined,
                  title: RenewalContactStrings.title,
                  note: RenewalContactStrings.subtitle,
                  page: const RenewalContactScreen(),
                ),
                const Divider(height: 1),
                row(
                  key: const Key('account-wallet-topup-contact'),
                  icon: Icons.account_balance_wallet_outlined,
                  title: WalletTopupContactStrings.title,
                  note: WalletTopupContactStrings.subtitle,
                  page: const WalletTopupContactScreen(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
