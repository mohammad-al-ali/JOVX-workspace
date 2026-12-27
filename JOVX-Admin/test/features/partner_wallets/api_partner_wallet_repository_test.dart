import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/data/api_partner_wallet_repository.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/domain/partner_wallets.dart';
import 'package:jovx_api_client/jovx_api_client.dart'
    show AuthTokens, JovxApi, TokenStore, createJovxDio;

class _Sent {
  _Sent(this.line, this.body);

  /// `METHOD path?query`.
  final String line;
  final Object? body;
}

class _Server implements HttpClientAdapter {
  ResponseBody Function(RequestOptions request) respond = (_) => _json(200, []);
  final requests = <_Sent>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    final bytes = <int>[];
    if (body != null) {
      await for (final chunk in body) {
        bytes.addAll(chunk);
      }
    }
    final query = options.uri.query;
    requests.add(
      _Sent(
        '${options.method} ${options.uri.path}${query.isEmpty ? '' : '?$query'}',
        bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes)),
      ),
    );
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens implements TokenStore {
  AuthTokens? tokens = const AuthTokens(
    accessToken: 'access',
    refreshToken: 'refresh',
  );
  @override
  Future<AuthTokens?> read() async => tokens;
  @override
  Future<void> write(AuthTokens value) async => tokens = value;
  @override
  Future<void> clear() async => tokens = null;
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);
ResponseBody _error(int status, String code) =>
    _json(status, {'code': code, 'status': status});

const _partnerId = '0d9d1b06-6a0f-4a5e-8f0b-2f7c1c1f8a11';
const _requestId = '7c2b6f3e-1d55-4c7e-9a40-3b1f2a9d0c55';
const _formId = '2f0f5f0a-93a4-4f0e-8a3c-5f1d6b7c8d9e';

Map<String, Object?> _view({
  String id = _requestId,
  String kind = 'TOPUP',
  String status = 'PENDING',
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'partnerId': _partnerId,
  'partnerName': ' Hope Store ',
  'kind': kind,
  'amount': 5000,
  'method': 'SHAM_CASH',
  'status': status,
  'createdAt': '2026-12-20T09:00:00Z',
  ...extra,
};

void main() {
  late _Server server;
  late ApiPartnerWalletRepository repository;

  setUp(() {
    server = _Server();
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())
      ..httpClientAdapter = server;
    repository = ApiPartnerWalletRepository(JovxApi(dio));
  });

  Future<PartnerWalletFailure> failureOf(
    Future<Object?> Function() call,
  ) async {
    try {
      await call();
    } on PartnerWalletException catch (error) {
      return error.reason;
    }
    fail('expected a PartnerWalletException');
  }

  test('pendingRequests asks for the waiting ones and keeps the kind', () async {
    server.respond = (_) => _json(200, [
      _view(extra: {'reference': ' R-1 ', 'note': ' paid in the office '}),
      _view(id: 'refund-1', kind: 'REFUND'),
      // A kind this app does not know cannot be decided here.
      _view(id: 'other-1', kind: 'TRANSFER_OUT'),
      // No id: nothing could be approved or refused.
      {'kind': 'TOPUP', 'amount': 1},
    ]);
    final topups = await repository.pendingRequests(WalletRequestKind.topup);
    expect(
      server.requests.single.line,
      'GET /api/v1/admin/wallets/requests?status=PENDING',
    );
    final request = topups.single;
    expect(request.id, _requestId);
    expect(request.partnerId, _partnerId);
    expect(request.partnerName, 'Hope Store');
    expect(request.kind, WalletRequestKind.topup);
    expect(request.amount, 5000);
    expect(request.method, WalletPaymentMethod.shamCash);
    expect(request.status, WalletRequestStatus.pending);
    expect(request.pending, isTrue);
    expect(request.reference, 'R-1');
    expect(request.note, 'paid in the office');
    expect(request.createdAt, DateTime.utc(2026, 12, 20, 9));
    expect(request.decidedAt, isNull);
    expect(request.payoutMethod, isNull);

    final refunds = await repository.pendingRequests(WalletRequestKind.refund);
    expect(refunds.single.id, 'refund-1');
  });

  test('approving a top-up sends no body', () async {
    server.respond = (_) => _json(200, _view(status: 'APPROVED'));
    final decided = await repository.approve(_requestId);
    final sent = server.requests.single;
    expect(
      sent.line,
      'POST /api/v1/admin/wallets/requests/$_requestId/approve',
    );
    expect(sent.body, isNull);
    expect(decided.status, WalletRequestStatus.approved);
  });

  test('approving a refund sends how the money was paid out', () async {
    server.respond = (_) => _json(
      200,
      _view(
        kind: 'REFUND',
        status: 'APPROVED',
        extra: {
          'decidedAt': '2026-12-21T10:00:00Z',
          'payoutMethod': 'TRANSFER',
          'payoutReference': 'TX-9',
        },
      ),
    );
    final decided = await repository.approve(
      _requestId,
      payoutMethod: WalletPaymentMethod.transfer,
      payoutReference: ' TX-9 ',
    );
    expect(server.requests.single.body, {
      'payoutMethod': 'TRANSFER',
      'payoutReference': 'TX-9',
    });
    expect(decided.kind, WalletRequestKind.refund);
    expect(decided.payoutMethod, WalletPaymentMethod.transfer);
    expect(decided.payoutReference, 'TX-9');
    expect(decided.decidedAt, DateTime.utc(2026, 12, 21, 10));
  });

  test('a blank payout reference is left out', () async {
    server.respond = (_) => _json(200, _view(kind: 'REFUND'));
    await repository.approve(
      _requestId,
      payoutMethod: WalletPaymentMethod.cash,
      payoutReference: '   ',
    );
    expect(server.requests.single.body, {'payoutMethod': 'CASH'});
  });

  test('reject sends the trimmed reason', () async {
    server.respond = (_) => _json(
      200,
      _view(status: 'REJECTED', extra: {'decisionReason': 'no payment'}),
    );
    final decided = await repository.reject(_requestId, '  no payment ');
    final sent = server.requests.single;
    expect(sent.line, 'POST /api/v1/admin/wallets/requests/$_requestId/reject');
    expect(sent.body, {'reason': 'no payment'});
    expect(decided.status, WalletRequestStatus.rejected);
    expect(decided.decisionReason, 'no payment');
  });

  test('summaries reads every wallet row', () async {
    server.respond = (_) => _json(200, [
      {
        'partnerId': _partnerId,
        'partnerName': ' Hope Store ',
        'partnerStatus': 'SUSPENDED',
        'balance': 800,
        'held': 200,
        'low': true,
        'pendingRequests': 2,
      },
      {'partnerId': 'p-2', 'partnerStatus': 'ACTIVE'},
      {'partnerId': 'p-3', 'partnerStatus': 'ARCHIVED'},
      {'partnerName': 'no id'},
    ]);
    final rows = await repository.summaries();
    expect(server.requests.single.line, 'GET /api/v1/admin/wallets');
    expect(rows, hasLength(3));
    expect(rows.first.partnerName, 'Hope Store');
    expect(rows.first.partnerStatus, WalletPartnerStatus.suspended);
    expect(rows.first.stopped, isTrue);
    expect(rows.first.balance, 800);
    expect(rows.first.held, 200);
    expect(rows.first.low, isTrue);
    expect(rows.first.pendingRequests, 2);
    expect(rows[1].stopped, isFalse);
    expect(rows[1].balance, 0);
    expect(rows[1].low, isFalse);
    expect(rows[2].partnerStatus, WalletPartnerStatus.unknown);
  });

  test('wallet reads the balance, the flags, the ledger and the requests', () async {
    server.respond = (_) => _json(200, {
      'partnerId': _partnerId,
      'partnerName': 'Hope Store',
      'partnerStatus': 'SUSPENDED',
      'frozen': true,
      'balance': 1500,
      'held': 300,
      'lowBalanceThreshold': 2000,
      'low': true,
      'minTopup': 1000,
      'maxTopup': 500000,
      'canRequestTopup': false,
      'canRequestRefund': false,
      'ledger': [
        {
          'delta': -300,
          'balanceAfter': 1500,
          'kind': 'REFUND_HELD',
          'createdAt': '2026-12-22T08:00:00Z',
        },
        {'delta': 40, 'balanceAfter': 1800, 'kind': 'SOMETHING_NEW'},
      ],
      'requests': [
        _view(id: 'refund-1', kind: 'REFUND'),
        _view(status: 'APPROVED'),
      ],
      'topupWhatsappPhone': null,
    });
    final wallet = await repository.wallet(_partnerId);
    expect(server.requests.single.line, 'GET /api/v1/admin/wallets/$_partnerId');
    expect(wallet.partnerId, _partnerId);
    expect(wallet.partnerStatus, WalletPartnerStatus.suspended);
    expect(wallet.frozen, isTrue);
    expect(wallet.balance, 1500);
    expect(wallet.held, 300);
    expect(wallet.low, isTrue);
    expect(wallet.lowBalanceThreshold, 2000);
    expect(wallet.minTopup, 1000);
    expect(wallet.maxTopup, 500000);
    expect(wallet.ledger.first.kind, WalletLedgerKind.refundHeld);
    expect(wallet.ledger.first.delta, -300);
    expect(wallet.ledger.first.balanceAfter, 1500);
    expect(wallet.ledger.first.createdAt, DateTime.utc(2026, 12, 22, 8));
    expect(wallet.ledger.last.kind, WalletLedgerKind.unknown);
    expect(wallet.requests.map((r) => r.id), ['refund-1', _requestId]);
    expect(wallet.requests.last.status, WalletRequestStatus.approved);
  });

  test('topUp sends the form id, the points and the method', () async {
    server.respond = (_) => _json(201, _view(status: 'APPROVED'));
    final stored = await repository.topUp(
      _partnerId,
      const DirectTopup(
        requestId: _formId,
        amount: 5000,
        method: WalletPaymentMethod.shamCash,
        reference: ' R-7 ',
        note: '  ',
      ),
    );
    final sent = server.requests.single;
    expect(sent.line, 'POST /api/v1/admin/wallets/$_partnerId/topups');
    expect(sent.body, {
      'requestId': _formId,
      'amount': 5000,
      'method': 'SHAM_CASH',
      'reference': 'R-7',
    });
    expect(stored.amount, 5000);
    expect(stored.status, WalletRequestStatus.approved);
  });

  test('an answer to a command that is not a request is a failure', () async {
    server.respond = (_) => _json(200, {'amount': 5});
    expect(
      await failureOf(() => repository.approve(_requestId)),
      PartnerWalletFailure.unknown,
    );
  });

  test('the server codes become failures', () async {
    const codes = {
      (404, 'WALLET_REQUEST_NOT_FOUND'): PartnerWalletFailure.requestNotFound,
      (409, 'WALLET_REQUEST_DECIDED'): PartnerWalletFailure.requestDecided,
      (404, 'PARTNER_NOT_FOUND'): PartnerWalletFailure.partnerNotFound,
      (409, 'PARTNER_NOT_ACTIVE'): PartnerWalletFailure.partnerNotActive,
      (400, 'TOPUP_OUT_OF_LIMITS'): PartnerWalletFailure.topupOutOfLimits,
      (400, 'PAYOUT_METHOD_REQUIRED'):
          PartnerWalletFailure.payoutMethodRequired,
      (409, 'REQUEST_ID_REUSED'): PartnerWalletFailure.requestIdReused,
      (400, 'INVALID_REQUEST'): PartnerWalletFailure.invalidRequest,
      (403, 'FORBIDDEN'): PartnerWalletFailure.forbidden,
      (500, 'INTERNAL_ERROR'): PartnerWalletFailure.unknown,
    };
    for (final entry in codes.entries) {
      server.respond = (_) => _error(entry.key.$1, entry.key.$2);
      expect(
        await failureOf(() => repository.approve(_requestId)),
        entry.value,
        reason: entry.key.$2,
      );
    }
  });

  test('no answer is a network failure', () async {
    server.respond = (request) => throw DioException.connectionError(
      requestOptions: request,
      reason: 'offline',
    );
    expect(
      await failureOf(repository.summaries),
      PartnerWalletFailure.network,
    );
  });
}
