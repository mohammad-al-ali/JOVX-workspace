import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_wallet_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_topup_whatsapp.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_wallet_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_wallet_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_wallet_screen.dart';

class _FakeWallet implements PartnerWalletRepository {
  _FakeWallet({this.balance = 5000, this.phone = '+963 944 111 222', this.canTopup = true, this.canRefund = true, this.frozen = false, this.refuse});

  int balance;
  int held = 0;
  String? phone;
  bool canTopup;
  bool canRefund;
  bool frozen;
  Object? refuse;
  final topups = <PartnerWalletDraft>[];
  final refunds = <PartnerWalletDraft>[];
  final requests = <PartnerWalletRequest>[];

  @override
  Future<PartnerWallet> wallet() async => PartnerWallet(
    balance: balance,
    held: held,
    low: balance < 200,
    lowBalanceThreshold: 200,
    frozen: frozen,
    partnerName: 'متجر الأمل',
    topupWhatsappPhone: phone,
    minTopup: 1000,
    maxTopup: 1000000,
    canRequestTopup: canTopup,
    canRequestRefund: canRefund,
    ledger: const [
      PartnerLedgerEntry(kind: PartnerLedgerKind.directTopup, delta: 5000, balanceAfter: 5000, createdAt: null),
      PartnerLedgerEntry(kind: PartnerLedgerKind.salePoints, delta: -40, balanceAfter: 4960, createdAt: null),
    ],
    requests: requests,
  );

  PartnerWalletRequest _made(PartnerWalletDraft d, PartnerWalletRequestKind k) => PartnerWalletRequest(
    id: 'r${requests.length + 1}',
    kind: k,
    amount: d.amount,
    method: d.method,
    status: PartnerWalletRequestStatus.pending,
    createdAt: null,
    reference: d.reference ?? '',
  );

  @override
  Future<PartnerWalletRequest> requestTopup(PartnerWalletDraft d) async {
    final e = refuse;
    if (e != null) throw e;
    topups.add(d);
    final r = _made(d, PartnerWalletRequestKind.topup);
    requests.add(r);
    return r;
  }

  @override
  Future<PartnerWalletRequest> requestRefund(PartnerWalletDraft d) async {
    final e = refuse;
    if (e != null) throw e;
    refunds.add(d);
    final r = _made(d, PartnerWalletRequestKind.refund);
    requests.add(r);
    balance -= d.amount;
    held += d.amount;
    return r;
  }
}

void main() {
  group('PartnerWalletController', () {
    test('a request is sent as typed and the wallet is read again', () async {
      final repo = _FakeWallet();
      final c = PartnerWalletController(repository: repo);
      await c.load();
      await c.submit(
        PartnerWalletRequestKind.refund,
        const PartnerWalletDraft(requestId: 'id-1', amount: 1000, method: PartnerPaymentMethod.shamCash, reference: ' 77 '),
      );
      expect(repo.refunds.single.requestId, 'id-1');
      expect(c.wallet.value!.balance, 4000, reason: 'the server holds the points; the phone only re-reads');
      expect(c.wallet.value!.held, 1000);
      c.dispose();
    });

    test('a refusal reaches the caller and nothing is re-read as success', () async {
      final repo = _FakeWallet(refuse: JovxApiException('TOPUP_OUT_OF_LIMITS', status: 400));
      final c = PartnerWalletController(repository: repo);
      await c.load();
      Object? caught;
      try {
        await c.submit(
          PartnerWalletRequestKind.topup,
          const PartnerWalletDraft(requestId: 'x', amount: 5, method: PartnerPaymentMethod.cash),
        );
      } catch (e) {
        caught = e;
      }
      expect(caught, isNotNull);
      expect(partnerWalletErrorText(caught!), JovxPartnerWalletStrings.errors['TOPUP_OUT_OF_LIMITS']);
      c.dispose();
    });

    test('unknown answers never show raw codes', () {
      expect(partnerWalletErrorText(JovxApiException('NEW_THING', status: 500)), JovxPartnerWalletStrings.unknownError);
    });
  });

  group('the wallet tab', () {
    final links = <Uri>[];
    Future<_FakeWallet> open(WidgetTester tester, _FakeWallet repo) async {
      links.clear();
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = PartnerWalletController(repository: repo)..load();
      addTearDown(c.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: PartnerWalletScreen(controller: c, openWhatsApp: (u) async { links.add(u); return true; }))),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('shows the balance and the ledger the server returned', (tester) async {
      await open(tester, _FakeWallet(balance: 12345));
      expect(find.text('12,345'), findsOneWidget);
      expect(find.text(JovxPartnerWalletStrings.kinds['directTopup']!), findsOneWidget);
      expect(find.byKey(const Key('wallet-topup')), findsOneWidget);
      expect(find.byKey(const Key('wallet-refund')), findsOneWidget);
    });

    testWidgets('an employee without top-up rights only sees what the server allows', (tester) async {
      await open(tester, _FakeWallet(canTopup: false, canRefund: false));
      expect(find.byKey(const Key('wallet-topup')), findsNothing);
      expect(find.byKey(const Key('wallet-refund')), findsNothing);
    });

    testWidgets('a frozen wallet shows the notice and no request buttons', (tester) async {
      await open(tester, _FakeWallet(frozen: true));
      expect(find.byKey(const Key('wallet-frozen')), findsOneWidget);
      expect(find.byKey(const Key('wallet-topup')), findsNothing);
    });

    testWidgets('a low balance shows the server\'s warning', (tester) async {
      await open(tester, _FakeWallet(balance: 50));
      expect(find.byKey(const Key('wallet-low')), findsOneWidget);
    });

    testWidgets('top-up asks only for points, sends the request, then opens WhatsApp with a ready message', (tester) async {
      final repo = await open(tester, _FakeWallet());
      await tester.tap(find.byKey(const Key('wallet-topup')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('wallet-method-cash')), findsNothing, reason: 'payment happens outside the system');

      await tester.enterText(find.byKey(const Key('wallet-amount')), '10');
      await tester.tap(find.byKey(const Key('wallet-send')));
      await tester.pumpAndSettle();
      expect(repo.topups, isEmpty, reason: 'below the server\'s minimum');
      expect(links, isEmpty);

      await tester.enterText(find.byKey(const Key('wallet-amount')), '25000');
      await tester.tap(find.byKey(const Key('wallet-send')));
      await tester.pumpAndSettle();

      expect(repo.topups, hasLength(1));
      expect(repo.topups.single.amount, 25000);
      expect(links, hasLength(1));
      expect(links.single.host, 'wa.me');
      expect(links.single.path, '/963944111222');
      expect(links.single.queryParameters['text'], contains('متجر الأمل'));
      expect(links.single.queryParameters['text'], contains('25000'));
      expect(find.text(JovxPartnerWalletStrings.statuses['pending']!), findsOneWidget);
    });

    testWidgets('no number set by the administration: the request is sent and the partner is told', (tester) async {
      final repo = await open(tester, _FakeWallet(phone: null));
      await tester.tap(find.byKey(const Key('wallet-topup')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('wallet-amount')), '5000');
      await tester.tap(find.byKey(const Key('wallet-send')));
      await tester.pumpAndSettle();
      expect(repo.topups, hasLength(1));
      expect(links, isEmpty);
      expect(find.text(JovxPartnerWalletStrings.topupSentNoWhatsapp), findsOneWidget);
    });

    testWidgets('refund: more than the balance is stopped before any request', (tester) async {
      final repo = await open(tester, _FakeWallet(balance: 3000));
      await tester.tap(find.byKey(const Key('wallet-refund')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('wallet-amount')), '3001');
      await tester.tap(find.byKey(const Key('wallet-send')));
      await tester.pumpAndSettle();
      expect(repo.refunds, isEmpty);
      expect(find.textContaining('3,000'), findsWidgets);
    });

    testWidgets('a refusal stays in the form with the Arabic reason', (tester) async {
      await open(tester, _FakeWallet(refuse: JovxApiException('PARTNER_NOT_ACTIVE', status: 409)));
      await tester.tap(find.byKey(const Key('wallet-topup')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('wallet-amount')), '5000');
      await tester.tap(find.byKey(const Key('wallet-send')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wallet-error')), findsOneWidget);
      expect(find.text(JovxPartnerWalletStrings.errors['PARTNER_NOT_ACTIVE']!), findsOneWidget);
    });
  });

  test('the WhatsApp link needs a number', () {
    expect(PartnerTopupWhatsApp.link(null, partnerName: 'a', points: 1), isNull);
    expect(PartnerTopupWhatsApp.link('  ', partnerName: 'a', points: 1), isNull);
  });
}
