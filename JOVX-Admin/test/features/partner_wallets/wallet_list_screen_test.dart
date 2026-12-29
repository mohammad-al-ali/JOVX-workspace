import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/domain/partner_wallets.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/partner_wallet_screen.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/wallet_list_screen.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/wallet_requests_screen.dart';
import 'package:jovx_admin_flutter/features/partners/partner_tools_sheet.dart';

import 'partner_wallets_fakes.dart';
import 'partner_wallets_harness.dart';

/// The wallet tiles never touch the old server.
class _NoLegacyServer extends Fake implements AdminRepository {}

void main() {
  late FakePartnerWallets wallets;

  setUp(() {
    wallets = FakePartnerWallets()
      ..rows = [
        walletRow(pendingRequests: 2),
        walletRow(
          partnerId: 'partner-2',
          partnerName: 'متجر النور',
          status: WalletPartnerStatus.suspended,
          balance: 700,
          held: 150,
          low: true,
        ),
        walletRow(
          partnerId: 'partner-3',
          partnerName: 'متجر السلام',
          balance: 900,
          low: true,
        ),
      ];
  });

  /// Picks a filter from the sheet behind the sliders button.
  Future<void> filter(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(const Key('search-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('wallet-filter-$name')));
    await tester.pumpAndSettle();
  }

  group('wallets list', () {
    testWidgets('shows every wallet, the stopped one first', (tester) async {
      await showWalletScreen(tester, wallets, const WalletListScreen());
      expect(find.text('أرصدة محافظ الشركاء'), findsOneWidget);
      expect(find.text('الرصيد: 700 نقطة'), findsOneWidget);
      expect(find.text('محجوز: 150 نقطة'), findsOneWidget);
      expect(find.text('موقوف'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('wallet-row-partner-2'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('wallet-row-partner-3'))).dy,
        ),
      );
    });

    testWidgets('the sheet counts and picks each group', (tester) async {
      await showWalletScreen(tester, wallets, const WalletListScreen());
      await tester.tap(find.byKey(const Key('search-filter')));
      await tester.pumpAndSettle();
      expect(find.text('متوقفة (1)'), findsOneWidget);
      expect(find.text('رصيد منخفض (2)'), findsOneWidget);
      expect(find.text('الكل (3)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wallet-filter-low')));
      await tester.pumpAndSettle();
      expect(find.text('متجر النور'), findsOneWidget);
      expect(find.text('متجر السلام'), findsOneWidget);
      expect(find.text('متجر الأمل'), findsNothing);

      await filter(tester, 'all');
      expect(find.byKey(const Key('wallet-row-partner-3')), findsOneWidget);
      // The filter only picks among the rows that were read.
      expect(wallets.summaryReads, 1);
    });

    testWidgets('a search by name narrows the rows', (tester) async {
      await showWalletScreen(tester, wallets, const WalletListScreen());
      await tester.enterText(find.byType(TextField), 'السلام');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wallet-row-partner-3')), findsOneWidget);
      expect(find.byKey(const Key('wallet-row-partner-2')), findsNothing);
    });

    testWidgets('an empty group says which one is empty', (tester) async {
      wallets.rows = [walletRow()];
      await showWalletScreen(tester, wallets, const WalletListScreen());
      expect(find.text('متجر الأمل'), findsOneWidget);
      await filter(tester, 'stopped');
      expect(find.text('لا توجد محافظ لحسابات متوقفة.'), findsOneWidget);
      await filter(tester, 'low');
      expect(find.text('لا توجد محافظ رصيدها منخفض.'), findsOneWidget);
    });

    testWidgets('a failed load offers retrying', (tester) async {
      wallets.readFailsWith = PartnerWalletFailure.network;
      await showWalletScreen(tester, wallets, const WalletListScreen());
      expect(find.textContaining('تعذر الاتصال بالخادم'), findsOneWidget);
      wallets.readFailsWith = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('متجر النور'), findsOneWidget);
    });

    testWidgets('a row opens the partner wallet and the list is read again', (
      tester,
    ) async {
      await showWalletScreen(tester, wallets, const WalletListScreen());
      await tester.tap(find.byKey(const Key('wallet-row-partner-2')));
      await tester.pumpAndSettle();
      final wallet = tester.widget<PartnerWalletScreen>(
        find.byType(PartnerWalletScreen),
      );
      expect(wallet.partnerId, 'partner-2');
      expect(wallet.partnerName, 'متجر النور');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(wallets.summaryReads, 2);
    });
  });

  group('the partner tools', () {
    Future<void> openTool(WidgetTester tester, String key) async {
      await showWalletScreen(
        tester,
        wallets,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPartnerTools(
                context,
                repository: _NoLegacyServer(),
                canReviewProducts: false,
                onAdd: () {},
              ),
              child: const Text('tools'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('tools'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('«شحن المحافظ» opens the top-up requests', (tester) async {
      await openTool(tester, 'open-wallet-topups');
      final screen = tester.widget<WalletRequestsScreen>(
        find.byType(WalletRequestsScreen),
      );
      expect(screen.kind, WalletRequestKind.topup);
      expect(wallets.requestReads, 1);
    });

    testWidgets('«استرجاع النقاط» opens the refund requests', (tester) async {
      await openTool(tester, 'open-wallet-refunds');
      final screen = tester.widget<WalletRequestsScreen>(
        find.byType(WalletRequestsScreen),
      );
      expect(screen.kind, WalletRequestKind.refund);
    });

    testWidgets('«أرصدة المحافظ» opens the wallets list', (tester) async {
      await openTool(tester, 'open-wallet-list');
      expect(find.byType(WalletListScreen), findsOneWidget);
      expect(wallets.summaryReads, 1);
    });
  });
}
