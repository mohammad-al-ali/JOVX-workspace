import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/domain/partner_wallets.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/partner_wallet_controller.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/wallet_list_controller.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/presentation/wallet_requests_controller.dart';

import 'partner_wallets_fakes.dart';

void main() {
  late FakePartnerWallets wallets;

  setUp(() {
    wallets = FakePartnerWallets()
      ..waiting = [
        walletRequest(),
        walletRequest(id: 'request-2', partnerName: 'متجر النور'),
        walletRequest(id: 'refund-1', kind: WalletRequestKind.refund),
      ];
  });

  group('WalletRequestsController', () {
    test('loads the waiting requests of its kind', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.refund,
      );
      expect(controller.loaded, isFalse);
      await controller.load();
      expect(controller.loaded, isTrue);
      expect(controller.failure, isNull);
      expect(controller.requests.single.id, 'refund-1');
    });

    test('a failed first load is a failure, not an empty list', () async {
      wallets.readFailsWith = PartnerWalletFailure.forbidden;
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.topup,
      );
      await controller.load();
      expect(controller.loaded, isFalse);
      expect(controller.failure, PartnerWalletFailure.forbidden);
    });

    test('a failed refresh keeps the rows that were loaded', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.topup,
      );
      await controller.load();
      wallets.readFailsWith = PartnerWalletFailure.network;
      await controller.load();
      expect(controller.requests, hasLength(2));
      expect(controller.failure, PartnerWalletFailure.network);
      wallets.readFailsWith = null;
      await controller.load();
      expect(controller.failure, isNull);
    });

    test('approve decides the request and reads the list again', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.topup,
      );
      await controller.load();
      wallets.gate = Completer<void>();
      final sending = controller.approve(controller.requests.first);
      expect(controller.busy, isTrue);
      expect(controller.decidingId, 'request-1');
      // A second command while one runs is not sent.
      expect(await controller.reject(controller.requests.last, 'x'), isFalse);
      expect(wallets.rejections, isEmpty);
      wallets.gate!.complete();
      expect(await sending, isTrue);
      expect(controller.busy, isFalse);
      expect(controller.decidingId, isNull);
      expect(controller.decisionFailure, isNull);
      expect(wallets.approvals.single.id, 'request-1');
      expect(wallets.approvals.single.method, isNull);
      expect(controller.requests.single.id, 'request-2');
      expect(wallets.requestReads, 2);
    });

    test('a refund approval carries the payout', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.refund,
      );
      await controller.load();
      final done = await controller.approve(
        controller.requests.single,
        payoutMethod: WalletPaymentMethod.transfer,
        payoutReference: 'TX-1',
      );
      expect(done, isTrue);
      expect(wallets.approvals.single, (
        id: 'refund-1',
        method: WalletPaymentMethod.transfer,
        reference: 'TX-1',
      ));
      expect(controller.requests, isEmpty);
    });

    test('reject sends the reason', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.topup,
      );
      await controller.load();
      expect(await controller.reject(controller.requests.first, 'لم يصل المبلغ'), isTrue);
      expect(wallets.rejections.single, (
        id: 'request-1',
        reason: 'لم يصل المبلغ',
      ));
      expect(controller.requests.single.id, 'request-2');
    });

    test('a refusal keeps the request and says why', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.topup,
      );
      await controller.load();
      wallets.commandFailsWith = PartnerWalletFailure.partnerNotActive;
      expect(await controller.approve(controller.requests.first), isFalse);
      expect(controller.decisionFailure, PartnerWalletFailure.partnerNotActive);
      expect(controller.requests, hasLength(2));
      // Nothing changed on the server, so nothing is read again.
      expect(wallets.requestReads, 1);
      wallets.commandFailsWith = null;
      expect(await controller.approve(controller.requests.first), isTrue);
      expect(controller.decisionFailure, isNull);
    });

    test('a request someone else decided leaves the list', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.topup,
      );
      await controller.load();
      final first = controller.requests.first;
      // Decided elsewhere after this list was read.
      wallets.waiting = [
        for (final r in wallets.waiting)
          if (r.id != first.id) r,
      ];
      wallets.commandFailsWith = PartnerWalletFailure.requestDecided;
      expect(await controller.approve(first), isFalse);
      expect(controller.decisionFailure, PartnerWalletFailure.requestDecided);
      expect(controller.requests.single.id, 'request-2');
      expect(wallets.requestReads, 2);
    });

    test('an answer that never arrived keeps the request', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.topup,
      );
      await controller.load();
      wallets.commandFailsWith = PartnerWalletFailure.network;
      expect(await controller.reject(controller.requests.first, 'سبب'), isFalse);
      expect(controller.decisionFailure, PartnerWalletFailure.network);
      expect(controller.requests, hasLength(2));
    });

    test('nothing is notified after dispose', () async {
      final controller = WalletRequestsController(
        wallets,
        WalletRequestKind.topup,
      );
      wallets.gate = Completer<void>();
      await controller.load();
      final sending = controller.approve(controller.requests.first);
      controller.dispose();
      wallets.gate!.complete();
      await sending;
    });
  });

  group('WalletListController', () {
    setUp(() {
      wallets.rows = [
        walletRow(),
        walletRow(
          partnerId: 'partner-2',
          partnerName: 'متجر النور',
          status: WalletPartnerStatus.suspended,
          balance: 700,
          low: true,
        ),
        walletRow(partnerId: 'partner-3', partnerName: 'متجر السلام', low: true),
      ];
    });

    test('opens on every wallet, stopped then low first; the filter picks', () async {
      final controller = WalletListController(wallets);
      await controller.load();
      expect(controller.filter, WalletListFilter.all);
      expect(controller.visible.map((r) => r.partnerId), [
        'partner-2',
        'partner-3',
        'partner-1',
      ]);
      controller.show(WalletListFilter.low);
      expect(controller.visible.map((r) => r.partnerId), [
        'partner-2',
        'partner-3',
      ]);
      controller.show(WalletListFilter.stopped);
      expect(controller.visible.single.partnerId, 'partner-2');
      controller.show(WalletListFilter.all);
      controller.setSearch('السلام');
      expect(controller.visible.single.partnerId, 'partner-3');
      // The filter and the search never ask the server again.
      expect(wallets.summaryReads, 1);
    });

    test('a failed first load is a failure; a failed refresh keeps the rows', () async {
      final controller = WalletListController(wallets);
      wallets.readFailsWith = PartnerWalletFailure.network;
      await controller.load();
      expect(controller.loaded, isFalse);
      expect(controller.failure, PartnerWalletFailure.network);
      wallets.readFailsWith = null;
      await controller.load();
      expect(controller.loaded, isTrue);
      expect(controller.failure, isNull);
      wallets.readFailsWith = PartnerWalletFailure.unknown;
      await controller.load();
      expect(controller.rows, hasLength(3));
      expect(controller.failure, PartnerWalletFailure.unknown);
    });
  });

  group('PartnerWalletController', () {
    PartnerWalletController controllerOf() => PartnerWalletController(
      wallets,
      'partner-1',
      newRequestId: () => 'form-1',
    );

    test('loads the wallet and splits its requests', () async {
      wallets.walletAnswer = partnerWallet(
        requests: [
          // Newest first, as the server sends them.
          walletRequest(id: 'new', kind: WalletRequestKind.refund),
          walletRequest(id: 'done', status: WalletRequestStatus.approved),
          walletRequest(id: 'old'),
        ],
      );
      final controller = controllerOf();
      await controller.load();
      expect(controller.wallet!.balance, 12000);
      // The oldest waiting request is the first to decide.
      expect(controller.waiting.map((r) => r.id), ['old', 'new']);
      expect(controller.decided.single.id, 'done');
    });

    test('a failed load says why and keeps a wallet that was read', () async {
      final controller = controllerOf();
      wallets.readFailsWith = PartnerWalletFailure.partnerNotFound;
      await controller.load();
      expect(controller.wallet, isNull);
      expect(controller.failure, PartnerWalletFailure.partnerNotFound);
      wallets.readFailsWith = null;
      await controller.load();
      wallets.readFailsWith = PartnerWalletFailure.network;
      await controller.load();
      expect(controller.wallet, isNotNull);
      expect(controller.failure, PartnerWalletFailure.network);
    });

    test('a decision reads the wallet again', () async {
      wallets.waiting = [walletRequest()];
      wallets.walletAnswer = partnerWallet(requests: [walletRequest()]);
      final controller = controllerOf();
      await controller.load();
      expect(await controller.approve(controller.waiting.single), isTrue);
      expect(wallets.walletReads, 2);
    });

    test('topUp records the top-up and reads the new balance', () async {
      final controller = controllerOf();
      await controller.load();
      expect(controller.newRequestId(), 'form-1');
      const topup = DirectTopup(
        requestId: 'form-1',
        amount: 3000,
        method: WalletPaymentMethod.cash,
      );
      wallets.gate = Completer<void>();
      final sending = controller.topUp(topup);
      expect(controller.busy, isTrue);
      // The same form pressed twice is sent once.
      expect(await controller.topUp(topup), isNull);
      wallets.gate!.complete();
      final stored = await sending;
      expect(stored!.amount, 3000);
      expect(controller.busy, isFalse);
      expect(controller.topupFailure, isNull);
      expect(wallets.topups.single.requestId, 'form-1');
      expect(controller.wallet!.balance, 15000);
      expect(
        controller.wallet!.ledger.first.kind,
        WalletLedgerKind.directTopup,
      );
    });

    test('a refused top-up says why and changes nothing', () async {
      final controller = controllerOf();
      await controller.load();
      wallets.commandFailsWith = PartnerWalletFailure.topupOutOfLimits;
      final stored = await controller.topUp(
        const DirectTopup(
          requestId: 'form-1',
          amount: 1,
          method: WalletPaymentMethod.other,
        ),
      );
      expect(stored, isNull);
      expect(controller.topupFailure, PartnerWalletFailure.topupOutOfLimits);
      expect(controller.busy, isFalse);
      expect(controller.wallet!.balance, 12000);
      expect(wallets.walletReads, 1);
    });

    test('the default request ids are distinct UUIDs', () {
      final controller = PartnerWalletController(wallets, 'partner-1');
      final first = controller.newRequestId();
      final second = controller.newRequestId();
      final uuid = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(first, matches(uuid));
      expect(second, matches(uuid));
      expect(first, isNot(second));
    });
  });
}
