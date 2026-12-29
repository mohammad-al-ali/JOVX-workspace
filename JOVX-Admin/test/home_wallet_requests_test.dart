import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_needs.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_task_strings.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/domain/partner_wallets.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/partner_wallets_providers.dart';

import 'features/partner_wallets/partner_wallets_fakes.dart';

void main() {
  testWidgets('Home counts the waiting wallet requests, each kind opening its own list', (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <AdminDestinationId>[];
    final wallets = FakePartnerWallets()
      ..waiting = [
        walletRequest(id: 'a', kind: WalletRequestKind.topup),
        walletRequest(id: 'b', kind: WalletRequestKind.topup),
        walletRequest(id: 'c', kind: WalletRequestKind.refund),
      ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [partnerWalletRepositoryProvider.overrideWithValue(wallets)],
        child: MaterialApp(
          theme: buildAdminTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeNeeds(
                capabilities: AdminCapabilities.forRole('super_admin'),
                onOpen: (intent) async => opened.add(intent.destination),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Finder tile(String name) => find.byKey(ValueKey('home-need-$name'));
    expect(find.descendant(of: tile('walletTopups'), matching: find.text(HomeTaskStrings.waiting(2))), findsOneWidget);
    expect(find.descendant(of: tile('walletRefunds'), matching: find.text(HomeTaskStrings.waiting(1))), findsOneWidget);

    await tester.tap(tile('walletTopups'));
    await tester.pumpAndSettle();
    await tester.tap(tile('walletRefunds'));
    await tester.pumpAndSettle();
    expect(opened, [AdminDestinationId.walletTopups, AdminDestinationId.walletRefunds]);
  });

  test('the notice of a wallet request opens its list, for who manages partners', () {
    final manager = AdminCapabilities.forRole('super_admin');
    for (final (action, destination) in [
      ('wallet_topups', AdminDestinationId.walletTopups),
      ('wallet_refunds', AdminDestinationId.walletRefunds),
    ]) {
      final intent = AdminRouteIntent.fromPayload({'action_type': action, 'action_value': 'request-1'});
      expect(intent.destination, destination);
      expect(AdminDestinationRegistry.canOpen(destination, manager), isTrue);
      expect(AdminDestinationRegistry.requiredCapability(destination), AdminCapability.partners);
    }
  });
}
