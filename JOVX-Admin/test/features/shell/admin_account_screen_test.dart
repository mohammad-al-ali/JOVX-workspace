import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_strings.dart';
import 'package:jovx_admin_flutter/features/shell/admin_account_screen.dart';
import 'package:jovx_admin_flutter/features/shell/admin_contact_numbers_screen.dart';
import 'package:jovx_admin_flutter/features/renewal_contact/presentation/renewal_contact_strings.dart';
import 'package:jovx_admin_flutter/features/wallet_topup_contact/presentation/wallet_topup_contact_strings.dart';

void main() {
  const identity = AdminIdentity(
    role: 'super_admin',
    userId: 'u-1',
    username: 'sami',
  );

  /// Opens the page and returns what its rows ask for.
  Future<List<AdminAccountAction>> open(
    WidgetTester tester, {
    required bool showContactSettings,
    Future<String> Function()? loadVersion,
  }) async {
    final picked = <AdminAccountAction>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: AdminAccountScreen(
            identity: identity,
            showContactSettings: showContactSettings,
            loadVersion: loadVersion ?? () async => '0.12.101+222',
            onAction: picked.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return picked;
  }

  testWidgets('shows who is signed in, without the account id', (tester) async {
    await open(tester, showContactSettings: true);

    expect(find.text('sami'), findsOneWidget);
    expect(find.text('u-1'), findsNothing);
    expect(find.text(AdminAccountStrings.contactNumbers), findsOneWidget);
    expect(
      find.text(const AppUpdateStrings().updatePageTitle),
      findsOneWidget,
    );
    expect(find.text('الإصدار \u20660.12.101+222\u2069'), findsOneWidget);
  });

  testWidgets('hides the contact entries from an account that may not change '
      'them', (tester) async {
    await open(tester, showContactSettings: false);

    expect(find.byKey(const Key('account-contact-numbers')), findsNothing);
    expect(find.byKey(const Key('account-logout')), findsOneWidget);
    expect(
      find.byKey(const Key('app-update-row')),
      findsOneWidget,
      reason: 'every staff account can update',
    );
  });

  testWidgets('each row asks for its own action', (tester) async {
    const taps = {
      'account-contact-numbers': AdminAccountAction.contactNumbers,
      'app-update-row': AdminAccountAction.appUpdate,
      'account-logout': AdminAccountAction.logout,
    };
    final picked = await open(tester, showContactSettings: true);
    for (final key in taps.keys) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }
    expect(picked, taps.values.toList());
  });

  testWidgets('the contact numbers are listed together', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AdminContactNumbersScreen()),
    );

    expect(find.text(RenewalContactStrings.title), findsOneWidget);
    expect(find.text(WalletTopupContactStrings.title), findsOneWidget);
  });

  testWidgets('a version that cannot be read leaves the page usable', (
    tester,
  ) async {
    await open(
      tester,
      showContactSettings: true,
      loadVersion: () async => throw StateError('no platform'),
    );

    expect(
      find.byKey(const Key('app-update-row')),
      findsOneWidget,
      reason: 'updating does not need the version',
    );
    expect(find.textContaining('الإصدار \u2066'), findsNothing);
    expect(find.byKey(const Key('account-logout')), findsOneWidget);
  });
}
