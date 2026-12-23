import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_strings.dart';
import 'package:jovx_admin_flutter/features/renewal_contact/presentation/renewal_contact_strings.dart';
import 'package:jovx_admin_flutter/features/shell/admin_account_sheet.dart';
import 'package:jovx_admin_flutter/features/wallet_topup_contact/presentation/wallet_topup_contact_strings.dart';

void main() {
  const identity = AdminIdentity(role: 'super_admin', userId: 'u-1', username: 'sami');

  /// Opens the sheet from a button and keeps what it returned.
  Future<List<AdminAccountAction?>> open(
    WidgetTester tester, {
    required bool showContactSettings,
    Future<String> Function()? loadVersion,
  }) async {
    final picked = <AdminAccountAction?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => picked.add(
                  await showAdminAccountSheet(
                    context,
                    identity: identity,
                    showContactSettings: showContactSettings,
                    loadVersion: loadVersion ?? () async => '0.12.101+222',
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return picked;
  }

  testWidgets('shows the account, both contact entries and the installed version', (tester) async {
    await open(tester, showContactSettings: true);

    expect(find.text('مسؤول sami'), findsOneWidget);
    expect(find.text('u-1'), findsOneWidget);
    expect(find.text(AdminAccountStrings.contactSettings), findsOneWidget);
    expect(find.text(RenewalContactStrings.title), findsOneWidget);
    expect(find.text(WalletTopupContactStrings.title), findsOneWidget);
    expect(find.text(const AppUpdateStrings().updatePageTitle), findsOneWidget);
    expect(find.text('الإصدار \u20660.12.101+222\u2069'), findsOneWidget);
  });

  testWidgets('hides the contact entries from an account that may not change them', (tester) async {
    await open(tester, showContactSettings: false);

    expect(find.text(AdminAccountStrings.contactSettings), findsNothing);
    expect(find.byKey(const Key('account-renewal-contact')), findsNothing);
    expect(find.byKey(const Key('account-wallet-topup-contact')), findsNothing);
    expect(find.byKey(const Key('account-logout')), findsOneWidget);
    expect(find.byKey(const Key('app-update-row')), findsOneWidget, reason: 'every staff account can update');
  });

  testWidgets('each entry closes the sheet with its own action', (tester) async {
    const taps = {
      'account-renewal-contact': AdminAccountAction.renewalContact,
      'account-wallet-topup-contact': AdminAccountAction.walletTopupContact,
      'account-logout': AdminAccountAction.logout,
      'app-update-row': AdminAccountAction.appUpdate,
    };
    for (final entry in taps.entries) {
      final picked = await open(tester, showContactSettings: true);
      await tester.ensureVisible(find.byKey(Key(entry.key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(entry.key)));
      await tester.pumpAndSettle();
      expect(picked, [entry.value], reason: entry.key);
      expect(find.byType(AdminAccountSheet), findsNothing);
    }
  });

  testWidgets('a version that cannot be read leaves the sheet usable', (tester) async {
    await open(
      tester,
      showContactSettings: true,
      loadVersion: () async => throw StateError('no platform'),
    );

    expect(find.byKey(const Key('app-update-row')), findsOneWidget, reason: 'updating does not need the version');
    expect(find.textContaining('الإصدار'), findsNothing);
    expect(find.byKey(const Key('account-logout')), findsOneWidget);
  });
}
