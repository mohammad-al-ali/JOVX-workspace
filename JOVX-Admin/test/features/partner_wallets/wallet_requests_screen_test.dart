import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/notifications/admin_push_service.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/domain/partner_wallets.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/partner_wallet_screen.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/wallet_requests_screen.dart';

import 'partner_wallets_fakes.dart';
import 'partner_wallets_harness.dart';

const _topups = WalletRequestsScreen(kind: WalletRequestKind.topup);
const _refunds = WalletRequestsScreen(kind: WalletRequestKind.refund);

void main() {
  late FakePartnerWallets wallets;

  setUp(() {
    wallets = FakePartnerWallets()
      ..waiting = [
        walletRequest(reference: 'R-1', note: 'دفع في المكتب'),
        walletRequest(id: 'request-2', partnerName: 'متجر النور', amount: 800),
        walletRequest(
          id: 'refund-1',
          kind: WalletRequestKind.refund,
          partnerName: 'متجر السلام',
          amount: 1200,
          method: WalletPaymentMethod.transfer,
        ),
      ];
  });

  group('top-up requests', () {
    testWidgets('shows the waiting top-ups and not the refunds', (tester) async {
      await showWalletScreen(tester, wallets, _topups);
      expect(find.text('طلبات شحن المحافظ'), findsOneWidget);
      expect(find.text('متجر الأمل'), findsOneWidget);
      expect(find.text('5,000 نقطة'), findsOneWidget);
      expect(find.text('طريقة الدفع: نقداً'), findsNWidgets(2));
      expect(find.text('المرجع: R-1'), findsOneWidget);
      expect(find.text('ملاحظة: دفع في المكتب'), findsOneWidget);
      expect(find.text('متجر النور'), findsOneWidget);
      expect(find.text('متجر السلام'), findsNothing);
    });

    testWidgets('a request that arrives while the page is open is added to it', (tester) async {
      wallets.waiting = [];
      await showWalletScreen(tester, wallets, _topups);
      expect(find.text('متجر النور'), findsNothing);
      wallets.waiting = [walletRequest(id: 'request-2', partnerName: 'متجر النور', amount: 800)];
      AdminPushService.instance.incomingRevision.value++;
      await tester.pumpAndSettle();
      expect(find.text('متجر النور'), findsOneWidget);
    });

    testWidgets('says so when nothing waits', (tester) async {
      wallets.waiting = [];
      await showWalletScreen(tester, wallets, _topups);
      expect(find.text('لا توجد طلبات شحن بانتظار المراجعة.'), findsOneWidget);
    });

    testWidgets('a failed load offers retrying', (tester) async {
      wallets.readFailsWith = PartnerWalletFailure.forbidden;
      await showWalletScreen(tester, wallets, _topups);
      expect(find.text('ليست لديك صلاحية إدارة محافظ الشركاء.'), findsOneWidget);
      expect(find.text('لا توجد طلبات شحن بانتظار المراجعة.'), findsNothing);
      wallets.readFailsWith = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('متجر الأمل'), findsOneWidget);
    });

    testWidgets('approving asks first, then tops the wallet up', (tester) async {
      await showWalletScreen(tester, wallets, _topups);
      await tester.tap(find.byKey(const Key('wallet-approve-request-1')));
      await tester.pumpAndSettle();
      expect(find.text('اعتماد شحن المحفظة؟'), findsOneWidget);
      expect(
        find.textContaining('ستُضاف 5,000 نقطة إلى محفظة «متجر الأمل»'),
        findsOneWidget,
      );
      expect(wallets.approvals, isEmpty);
      await tester.tap(dialogButton('اعتماد الشحن'));
      await tester.pumpAndSettle();
      expect(wallets.approvals.single.id, 'request-1');
      expect(wallets.approvals.single.method, isNull);
      expect(find.text('تم شحن المحفظة.'), findsOneWidget);
      expect(find.text('متجر الأمل'), findsNothing);
      expect(find.text('متجر النور'), findsOneWidget);
    });

    testWidgets('backing out of the confirmation sends nothing', (tester) async {
      await showWalletScreen(tester, wallets, _topups);
      await tester.tap(find.byKey(const Key('wallet-approve-request-1')));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('رجوع'));
      await tester.pumpAndSettle();
      expect(wallets.approvals, isEmpty);
      expect(find.text('متجر الأمل'), findsOneWidget);
    });

    testWidgets('refusing needs the reason the server requires', (tester) async {
      await showWalletScreen(tester, wallets, _topups);
      await tester.tap(find.byKey(const Key('wallet-reject-request-2')));
      await tester.pumpAndSettle();
      expect(find.text('رفض طلب الشحن؟'), findsOneWidget);
      const confirm = Key('wallet-reject-confirm');
      expect(enabled(tester, confirm), isFalse);
      await tester.enterText(
        find.byKey(const Key('wallet-reject-reason')),
        '   ',
      );
      await tester.pump();
      expect(enabled(tester, confirm), isFalse);
      await tester.enterText(
        find.byKey(const Key('wallet-reject-reason')),
        ' لم يصل المبلغ ',
      );
      await tester.pump();
      await tester.tap(find.byKey(confirm));
      await tester.pumpAndSettle();
      expect(wallets.rejections.single, (
        id: 'request-2',
        reason: 'لم يصل المبلغ',
      ));
      expect(find.text('تم رفض الطلب.'), findsOneWidget);
      expect(find.text('متجر النور'), findsNothing);
    });

    testWidgets('a refusal of the server is told and the request stays', (
      tester,
    ) async {
      wallets.commandFailsWith = PartnerWalletFailure.partnerNotActive;
      await showWalletScreen(tester, wallets, _topups);
      await tester.tap(find.byKey(const Key('wallet-approve-request-1')));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('اعتماد الشحن'));
      await tester.pumpAndSettle();
      expect(
        find.text('حساب الشريك غير فعّال، ولا تُشحن محفظته قبل تفعيله.'),
        findsOneWidget,
      );
      expect(find.text('متجر الأمل'), findsOneWidget);
    });

    testWidgets('an answer that never arrived is not called a refusal', (
      tester,
    ) async {
      wallets.commandFailsWith = PartnerWalletFailure.network;
      await showWalletScreen(tester, wallets, _topups);
      await tester.tap(find.byKey(const Key('wallet-approve-request-1')));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('اعتماد الشحن'));
      await tester.pumpAndSettle();
      expect(find.textContaining('تعذر تأكيد النتيجة'), findsOneWidget);
      expect(find.text('متجر الأمل'), findsOneWidget);
    });

    testWidgets('every decision is disabled while one is being sent', (
      tester,
    ) async {
      wallets.gate = Completer<void>();
      await showWalletScreen(tester, wallets, _topups);
      await tester.tap(find.byKey(const Key('wallet-approve-request-1')));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('اعتماد الشحن'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(enabled(tester, const Key('wallet-approve-request-1')), isFalse);
      expect(enabled(tester, const Key('wallet-approve-request-2')), isFalse);
      expect(enabled(tester, const Key('wallet-reject-request-2')), isFalse);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      wallets.gate!.complete();
      await tester.pumpAndSettle();
      expect(enabled(tester, const Key('wallet-approve-request-2')), isTrue);
    });

    testWidgets('a request opens its partner wallet and is read again after', (
      tester,
    ) async {
      await showWalletScreen(tester, wallets, _topups);
      await tester.tap(find.byKey(const Key('wallet-open-request-1')));
      await tester.pumpAndSettle();
      final wallet = tester.widget<PartnerWalletScreen>(
        find.byType(PartnerWalletScreen),
      );
      expect(wallet.partnerId, 'partner-1');
      expect(wallet.partnerName, 'متجر الأمل');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(wallets.requestReads, 2);
    });
  });

  group('refund requests', () {
    testWidgets('shows the waiting refunds and how the money is wanted', (
      tester,
    ) async {
      await showWalletScreen(tester, wallets, _refunds);
      expect(find.text('طلبات استرجاع النقاط'), findsOneWidget);
      expect(find.text('متجر السلام'), findsOneWidget);
      expect(find.text('1,200 نقطة'), findsOneWidget);
      expect(find.text('طريقة استلام المبلغ: حوالة'), findsOneWidget);
      expect(find.text('متجر الأمل'), findsNothing);
    });

    testWidgets('says so when nothing waits', (tester) async {
      wallets.waiting = [];
      await showWalletScreen(tester, wallets, _refunds);
      expect(
        find.text('لا توجد طلبات استرجاع بانتظار المراجعة.'),
        findsOneWidget,
      );
    });

    testWidgets('approving needs how the money was paid out', (tester) async {
      await showWalletScreen(tester, wallets, _refunds);
      await tester.tap(find.byKey(const Key('wallet-approve-refund-1')));
      await tester.pumpAndSettle();
      expect(find.text('اعتماد استرجاع النقاط؟'), findsOneWidget);
      expect(
        find.textContaining('ستخرج 1,200 نقطة المحجوزة من محفظة «متجر السلام»'),
        findsOneWidget,
      );
      const confirm = Key('wallet-approve-confirm');
      expect(enabled(tester, confirm), isFalse);
      await tester.tap(find.byKey(const Key('wallet-method-transfer')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('wallet-payout-reference')),
        ' TX-9 ',
      );
      await tester.tap(find.byKey(confirm));
      await tester.pumpAndSettle();
      expect(wallets.approvals.single, (
        id: 'refund-1',
        method: WalletPaymentMethod.transfer,
        reference: 'TX-9',
      ));
      expect(find.text('تم اعتماد الاسترجاع.'), findsOneWidget);
      expect(find.text('متجر السلام'), findsNothing);
    });

    testWidgets('refusing says the held points go back', (tester) async {
      await showWalletScreen(tester, wallets, _refunds);
      await tester.tap(find.byKey(const Key('wallet-reject-refund-1')));
      await tester.pumpAndSettle();
      expect(find.text('رفض طلب الاسترجاع؟'), findsOneWidget);
      expect(
        find.textContaining('تعود 1,200 نقطة المحجوزة إلى رصيد الشريك'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('wallet-reject-reason')),
        'بيانات الحساب ناقصة',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('wallet-reject-confirm')));
      await tester.pumpAndSettle();
      expect(wallets.rejections.single.reason, 'بيانات الحساب ناقصة');
      expect(wallets.approvals, isEmpty);
    });
  });
}
