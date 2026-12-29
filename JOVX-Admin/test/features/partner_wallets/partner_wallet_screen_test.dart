import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/domain/partner_wallets.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/partner_wallet_screen.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/wallet_topup_screen.dart';

import 'partner_wallets_fakes.dart';
import 'partner_wallets_harness.dart';

const _screen = PartnerWalletScreen(
  partnerId: 'partner-1',
  partnerName: 'متجر الأمل',
);

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  late FakePartnerWallets wallets;

  setUp(() => wallets = FakePartnerWallets());

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  TextField field(WidgetTester tester, String key) =>
      tester.widget<TextField>(find.byKey(Key(key)));

  group('the wallet', () {
    testWidgets('shows the balance, the held points and the movements', (
      tester,
    ) async {
      wallets.walletAnswer = partnerWallet(
        held: 300,
        ledger: [
          WalletLedgerEntry(
            kind: WalletLedgerKind.refundHeld,
            delta: -300,
            balanceAfter: 12000,
            createdAt: DateTime.utc(2026, 12, 22, 8),
          ),
          WalletLedgerEntry(
            kind: WalletLedgerKind.directTopup,
            delta: 5000,
            balanceAfter: 12300,
            createdAt: DateTime.utc(2026, 12, 21, 8),
          ),
        ],
      );
      await showWalletScreen(tester, wallets, _screen);
      expect(find.text('متجر الأمل'), findsOneWidget);
      expect(find.text('فعّال'), findsOneWidget);
      expect(textOf(tester, 'wallet-balance'), '12,000 نقطة');
      expect(textOf(tester, 'wallet-held'), '300 نقطة');
      expect(find.byKey(const Key('wallet-frozen')), findsNothing);
      expect(find.byKey(const Key('wallet-low')), findsNothing);
      expect(find.text('حجز نقاط لطلب استرجاع'), findsOneWidget);
      expect(find.text('-300'), findsOneWidget);
      expect(find.text('شحن من الإدارة'), findsOneWidget);
      expect(find.text('+5,000'), findsOneWidget);
      expect(find.textContaining('الرصيد بعدها: 12,300 نقطة'), findsOneWidget);
      expect(find.byKey(const Key('wallet-topup-open')), findsOneWidget);
    });

    testWidgets('a wallet without movements says so', (tester) async {
      await showWalletScreen(tester, wallets, _screen);
      expect(find.text('لا توجد حركات على هذه المحفظة بعد.'), findsOneWidget);
    });

    testWidgets('a stopped partner shows why and has no top-up', (tester) async {
      wallets.walletAnswer = partnerWallet(
        status: WalletPartnerStatus.suspended,
        frozen: true,
        low: true,
        balance: 700,
      );
      await showWalletScreen(tester, wallets, _screen);
      expect(find.text('موقوف'), findsOneWidget);
      expect(find.byKey(const Key('wallet-frozen')), findsOneWidget);
      expect(
        find.text('الرصيد أقل من حد التنبيه (2,000 نقطة).'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wallet-topup-open')), findsNothing);
    });

    testWidgets('a failed load offers retrying', (tester) async {
      wallets.readFailsWith = PartnerWalletFailure.partnerNotFound;
      await showWalletScreen(tester, wallets, _screen);
      expect(find.text('الشريك غير موجود.'), findsOneWidget);
      expect(find.byKey(const Key('wallet-balance')), findsNothing);
      wallets.readFailsWith = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'wallet-balance'), '12,000 نقطة');
    });

    testWidgets('a failed refresh keeps the wallet and says it is old', (
      tester,
    ) async {
      await showWalletScreen(tester, wallets, _screen);
      wallets.readFailsWith = PartnerWalletFailure.network;
      // Pulling the page down reads the wallet again.
      tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show();
      await tester.pumpAndSettle();
      expect(textOf(tester, 'wallet-balance'), '12,000 نقطة');
      expect(find.textContaining('المعروض آخر بيانات محمّلة'), findsOneWidget);
    });

    testWidgets('decides its waiting requests and reads the wallet again', (
      tester,
    ) async {
      final refund = walletRequest(
        id: 'refund-1',
        kind: WalletRequestKind.refund,
        amount: 300,
      );
      wallets
        ..waiting = [refund]
        ..walletAnswer = partnerWallet(held: 300, requests: [refund]);
      await showWalletScreen(tester, wallets, _screen);
      expect(find.text('طلبات بانتظار المراجعة'), findsOneWidget);
      expect(find.text('طلب استرجاع'), findsOneWidget);
      // The wallet is already on screen: the card has no door to it.
      expect(find.byKey(const Key('wallet-open-refund-1')), findsNothing);
      await tester.tap(find.byKey(const Key('wallet-reject-refund-1')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('wallet-reject-reason')),
        'طلب مكرر',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('wallet-reject-confirm')));
      await tester.pumpAndSettle();
      expect(wallets.rejections.single, (id: 'refund-1', reason: 'طلب مكرر'));
      expect(wallets.walletReads, 2);
      expect(find.text('تم رفض الطلب.'), findsOneWidget);
    });

    testWidgets('the past requests show what was decided', (tester) async {
      wallets.walletAnswer = partnerWallet(
        requests: [
          walletRequest(
            id: 'refund-9',
            kind: WalletRequestKind.refund,
            amount: 900,
            status: WalletRequestStatus.approved,
            method: WalletPaymentMethod.transfer,
            payoutMethod: WalletPaymentMethod.shamCash,
            payoutReference: 'TX-4',
          ),
          walletRequest(
            id: 'topup-9',
            amount: 400,
            status: WalletRequestStatus.rejected,
            decisionReason: 'لم يصل المبلغ',
          ),
        ],
      );
      await showWalletScreen(tester, wallets, _screen);
      expect(find.text('طلبات بانتظار المراجعة'), findsNothing);
      await tester.tap(find.byKey(const Key('wallet-section-requests')));
      await tester.pumpAndSettle();
      expect(find.text('طلب استرجاع • 900 نقطة'), findsOneWidget);
      expect(find.text('مقبول'), findsOneWidget);
      expect(find.text('دُفع للشريك: شام كاش'), findsOneWidget);
      expect(find.text('مرجع الدفع: TX-4'), findsOneWidget);
      expect(find.text('طلب شحن • 400 نقطة'), findsOneWidget);
      expect(find.text('مرفوض'), findsOneWidget);
      expect(find.text('سبب الرفض: لم يصل المبلغ'), findsOneWidget);
    });
  });

  group('the administration top-up', () {
    Future<void> openForm(WidgetTester tester) async {
      await showWalletScreen(tester, wallets, _screen);
      await tester.tap(find.byKey(const Key('wallet-topup-open')));
      await tester.pumpAndSettle();
      expect(find.byType(WalletTopupScreen), findsOneWidget);
    }

    Future<void> fill(WidgetTester tester, String points) async {
      await tester.enterText(
        find.byKey(const Key('wallet-topup-amount')),
        points,
      );
      await tester.tap(find.byKey(const Key('wallet-method-cash')));
      await tester.pump();
    }

    Future<void> send(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('wallet-topup-submit')));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the limits the server set', (tester) async {
      await openForm(tester);
      expect(
        find.text('من 1,000 إلى 500,000 نقطة في العملية الواحدة'),
        findsOneWidget,
      );
    });

    testWidgets('asks for the points and the method before anything is sent', (
      tester,
    ) async {
      await openForm(tester);
      await send(tester);
      expect(find.text('أدخل عدد نقاط صحيحاً أكبر من صفر.'), findsOneWidget);
      expect(find.text('اختر طريقة الدفع.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(wallets.topups, isEmpty);
    });

    testWidgets('confirms, tops up and shows the new balance', (tester) async {
      await openForm(tester);
      // Arabic digits are typed on many keyboards.
      await fill(tester, '٣٠٠٠');
      await tester.enterText(
        find.byKey(const Key('wallet-topup-reference')),
        ' إيصال 12 ',
      );
      await send(tester);
      expect(find.text('تأكيد شحن المحفظة'), findsOneWidget);
      expect(
        find.text(
          'ستُضاف 3,000 نقطة إلى محفظة «متجر الأمل» فوراً. هل استُلمت قيمتها؟',
        ),
        findsOneWidget,
      );
      expect(wallets.topups, isEmpty);
      await tester.tap(dialogButton('تم الاستلام، اشحن'));
      await tester.pumpAndSettle();
      final sent = wallets.topups.single;
      expect(sent.amount, 3000);
      expect(sent.method, WalletPaymentMethod.cash);
      expect(sent.reference, 'إيصال 12');
      expect(sent.note, '');
      expect(sent.requestId, matches(_uuid));
      expect(find.byType(WalletTopupScreen), findsNothing);
      expect(find.text('شُحنت المحفظة بـ 3,000 نقطة.'), findsOneWidget);
      expect(textOf(tester, 'wallet-balance'), '15,000 نقطة');
    });

    testWidgets('backing out of the confirmation sends nothing', (tester) async {
      await openForm(tester);
      await fill(tester, '3000');
      await send(tester);
      await tester.tap(dialogButton('رجوع'));
      await tester.pumpAndSettle();
      expect(wallets.topups, isEmpty);
      expect(find.byType(WalletTopupScreen), findsOneWidget);
    });

    testWidgets('a refusal of the server stays on the form to be corrected', (
      tester,
    ) async {
      wallets.commandFailsWith = PartnerWalletFailure.topupOutOfLimits;
      await openForm(tester);
      await fill(tester, '5');
      await send(tester);
      await tester.tap(dialogButton('تم الاستلام، اشحن'));
      await tester.pumpAndSettle();
      expect(
        find.text('عدد النقاط خارج حدود الشحن المسموح بها.'),
        findsOneWidget,
      );
      expect(find.byType(WalletTopupScreen), findsOneWidget);
      expect(field(tester, 'wallet-topup-amount').enabled, isTrue);
      expect(find.text('شحن المحفظة'), findsOneWidget);
    });

    testWidgets('an answer that never arrived locks the form and the retry '
        'sends the same top-up', (tester) async {
      wallets.commandFailsWith = PartnerWalletFailure.network;
      await openForm(tester);
      await fill(tester, '3000');
      await send(tester);
      await tester.tap(dialogButton('تم الاستلام، اشحن'));
      await tester.pumpAndSettle();
      expect(find.textContaining('تعذر تأكيد الشحن'), findsOneWidget);
      expect(field(tester, 'wallet-topup-amount').enabled, isFalse);
      expect(field(tester, 'wallet-topup-reference').enabled, isFalse);
      expect(find.text('إعادة إرسال الشحن نفسه'), findsOneWidget);

      wallets.commandFailsWith = null;
      await send(tester);
      await tester.tap(dialogButton('تم الاستلام، اشحن'));
      await tester.pumpAndSettle();
      expect(wallets.topups, hasLength(2));
      expect(wallets.topups.last.requestId, wallets.topups.first.requestId);
      expect(wallets.topups.last.amount, 3000);
      expect(find.byType(WalletTopupScreen), findsNothing);
      expect(find.text('شُحنت المحفظة بـ 3,000 نقطة.'), findsOneWidget);
    });

    testWidgets('a new form has a new request id', (tester) async {
      await openForm(tester);
      await fill(tester, '1000');
      await send(tester);
      await tester.tap(dialogButton('تم الاستلام، اشحن'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wallet-topup-open')));
      await tester.pumpAndSettle();
      await fill(tester, '2000');
      await send(tester);
      await tester.tap(dialogButton('تم الاستلام، اشحن'));
      await tester.pumpAndSettle();
      expect(wallets.topups, hasLength(2));
      expect(
        wallets.topups.last.requestId,
        isNot(wallets.topups.first.requestId),
      );
    });

    testWidgets('leaving the form without a result reads the wallet again', (
      tester,
    ) async {
      await openForm(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(wallets.walletReads, 2);
    });
  });
}
