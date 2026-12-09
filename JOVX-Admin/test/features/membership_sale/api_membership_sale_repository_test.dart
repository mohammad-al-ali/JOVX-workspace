import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/membership_sale/data/api_membership_sale_repository.dart';
import 'package:jovx_admin_flutter/features/membership_sale/domain/membership_sale.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Request {
  _Request(this.method, this.path, this.body);
  final String method;
  final String path;
  final Object? body;
  @override
  String toString() => '$method $path';
}

class _Server implements HttpClientAdapter {
  ResponseBody Function(_Request request) respond = (_) => _json(200, []);
  final requests = <_Request>[];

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
    final request = _Request(
      options.method,
      options.uri.path,
      bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes)),
    );
    requests.add(request);
    return respond(request);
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

const _requestId = '4b7c2f0e-0c1d-4e7a-9a53-1f2e3d4c5b6a';
const _planId = '0d9d1b06-6a0f-4a5e-8f0b-2f7c1c1f8a11';

const _sale = MembershipSale(
  name: ' Ahmad ',
  phone: ' 0944123456 ',
  cardCode: ' JOVX-000123 ',
  recoveryCode: ' rc-abcd-efgh-2345 ',
  planId: _planId,
  paymentMethod: SalePaymentMethod.transfer,
  paymentReference: ' TX-9 ',
);

void main() {
  late _Server server;
  late ApiMembershipSaleRepository repository;

  setUp(() {
    server = _Server();
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())
      ..httpClientAdapter = server;
    repository = ApiMembershipSaleRepository(JovxApi(dio));
  });

  Future<MembershipSaleFailure> failureOf(
    Future<Object?> Function() call,
  ) async {
    try {
      await call();
    } on MembershipSaleException catch (error) {
      return error.reason;
    }
    fail('expected a MembershipSaleException');
  }

  test('activePlans reads the plans and leaves inactive ones out', () async {
    server.respond = (_) => _json(200, [
      {
        'id': _planId,
        'name': ' Platinum ',
        'priceAmount': 150000,
        'currency': 'SYP',
        'durationMonths': 12,
        'familySlots': 2,
        'active': true,
      },
      {
        'id': 'p-old',
        'name': 'Old',
        'priceAmount': 1,
        'currency': 'SYP',
        'durationMonths': 1,
        'familySlots': 0,
        'active': false,
      },
    ]);
    final plans = await repository.activePlans();
    expect(
      server.requests.single.toString(),
      'GET /api/v1/admin/membership-plans',
    );
    expect(plans.single.id, _planId);
    expect(plans.single.name, 'Platinum');
    expect(plans.single.priceAmount, 150000);
    expect(plans.single.currency, 'SYP');
    expect(plans.single.durationMonths, 12);
  });

  test('activePlans reports a refused call', () async {
    server.respond = (_) => _error(403, 'FORBIDDEN');
    expect(
      await failureOf(repository.activePlans),
      MembershipSaleFailure.forbidden,
    );
  });

  test(
    'sell posts the sale with the request id and reads the result',
    () async {
      server.respond = (_) => _json(200, {
        'memberId': 'm-1',
        'memberNumber': 'JX-000042',
        'expiresAt': '2027-12-08T10:00:00Z',
      });
      final sold = await repository.sell(_requestId, _sale);
      expect(server.requests.single.toString(), 'POST /api/v1/admin/members');
      final body = server.requests.single.body as Map;
      expect(body['requestId'], _requestId);
      expect(body['name'], 'Ahmad');
      expect(body['phone'], '0944123456');
      expect(body['cardCode'], 'JOVX-000123');
      // Sent as typed (trimmed): the server normalizes and judges the code.
      expect(body['recoveryCode'], 'rc-abcd-efgh-2345');
      expect(body['planId'], _planId);
      expect(body['payment'], {'method': 'TRANSFER', 'reference': 'TX-9'});
      expect(sold.memberNumber, 'JX-000042');
      expect(sold.expiresAt, DateTime.utc(2027, 12, 8, 10));
    },
  );

  test('sell leaves an empty payment reference out', () async {
    server.respond = (_) => _json(200, {'memberNumber': 'JX-1'});
    await repository.sell(
      _requestId,
      const MembershipSale(
        name: 'A',
        phone: '0944123456',
        cardCode: 'C',
        recoveryCode: 'ABCDEFGH2345',
        planId: _planId,
        paymentMethod: SalePaymentMethod.cash,
      ),
    );
    final payment = (server.requests.single.body as Map)['payment'] as Map;
    expect(payment, {'method': 'CASH'});
  });

  group('sale errors', () {
    Future<MembershipSaleFailure> sell(int status, String code) {
      server.respond = (_) => _error(status, code);
      return failureOf(() => repository.sell(_requestId, _sale));
    }

    const cases = {
      (400, 'INVALID_CARD_CODE'): MembershipSaleFailure.invalidCardCode,
      (400, 'INVALID_RECOVERY_CODE'): MembershipSaleFailure.invalidRecoveryCode,
      (400, 'INVALID_REQUEST'): MembershipSaleFailure.invalidRequest,
      (400, 'SOMETHING_ELSE'): MembershipSaleFailure.invalidRequest,
      (409, 'CARD_NOT_AVAILABLE'): MembershipSaleFailure.cardNotAvailable,
      (409, 'PHONE_ALREADY_REGISTERED'): MembershipSaleFailure.phoneTaken,
      (404, 'PLAN_NOT_FOUND'): MembershipSaleFailure.planNotFound,
      (409, 'PLAN_INACTIVE'): MembershipSaleFailure.planInactive,
      (409, 'REQUEST_ID_REUSED'): MembershipSaleFailure.requestIdReused,
      (403, 'FORBIDDEN'): MembershipSaleFailure.forbidden,
      (500, 'BOOM'): MembershipSaleFailure.unknown,
    };
    for (final entry in cases.entries) {
      test('${entry.key.$1} ${entry.key.$2}', () async {
        expect(await sell(entry.key.$1, entry.key.$2), entry.value);
      });
    }

    test('401 with no session left', () async {
      final dio = createJovxDio(
        baseUrl: 'http://test',
        tokens: _Tokens()..tokens = null,
      )..httpClientAdapter = server;
      final bare = ApiMembershipSaleRepository(JovxApi(dio));
      server.respond = (_) => _error(401, 'UNAUTHENTICATED');
      expect(
        await failureOf(() => bare.sell(_requestId, _sale)),
        MembershipSaleFailure.sessionEnded,
      );
    });

    test('network down', () async {
      server.respond = (_) => throw DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      );
      expect(
        await failureOf(() => repository.sell(_requestId, _sale)),
        MembershipSaleFailure.network,
      );
    });
  });
}
