import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_file/data/api_partner_file_repository.dart';
import 'package:jovx_admin_flutter/features/partner_file/domain/partner_file.dart';
import 'package:jovx_admin_flutter/features/partners_list/domain/partners_list.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Request {
  _Request(this.method, this.path, this.body);
  final String method;
  final String path;
  final Object? body;
}

class _Server implements HttpClientAdapter {
  ResponseBody Function(_Request request) respond = (_) => _json(200, {});
  final requests = <_Request>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    final bytes = <int>[];
    if (body != null) {
      await for (final chunk in body) {
        bytes.addAll(chunk);
      }
    }
    final request = _Request(options.method, options.uri.path, bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes)));
    requests.add(request);
    return respond(request);
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens implements TokenStore {
  AuthTokens? tokens = const AuthTokens(accessToken: 'access', refreshToken: 'refresh');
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

void main() {
  late _Server server;
  late ApiPartnerFileRepository repository;

  setUp(() {
    server = _Server();
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
    repository = ApiPartnerFileRepository(JovxApi(dio));
  });

  Future<PartnerFileFailure> failureOf(Future<Object?> Function() call) async {
    try {
      await call();
    } on PartnerFileException catch (error) {
      return error.reason;
    }
    fail('expected a PartnerFileException');
  }

  test('load maps the partner, its state and its stores', () async {
    server.respond = (_) => _json(200, {
      'partnerId': 'p1',
      'ownerName': ' خالد ',
      'phone': '0944123456',
      'status': 'SUSPENDED',
      'statusReason': 'مخالفة',
      'minimumDiscountPercent': 12.5,
      'tier': 'GOLD',
      'tierExpiresOn': '2027-03-01',
      'pointsPercent': 5,
      'partnerContactPhone': '+963944123456',
      'stores': [
        {
          'id': 's1',
          'name': 'محمصة الحارة',
          'categoryName': 'الطعام',
          'cityName': 'دمشق',
          'addressName': 'المزة',
          'status': 'ACTIVE',
          'latitude': 33.5,
          'longitude': 36.3,
        },
        {'id': 's2', 'name': 'فرع ثانٍ', 'status': 'SUSPENDED'},
      ],
    });
    final file = await repository.load('p1');
    expect(server.requests.single.method, 'GET');
    expect(server.requests.single.path, '/api/v1/admin/partners/p1');
    expect(file.name, 'محمصة الحارة');
    expect(file.ownerName, 'خالد');
    expect(file.status, PartnerStatus.suspended);
    expect(file.statusReason, 'مخالفة');
    expect(file.discountPercent, 12.5);
    expect(file.tier, 'GOLD');
    expect(file.tierExpiresOn, DateTime(2027, 3, 1));
    expect(file.pointsPercent, 5);
    expect(file.contactPhone, '+963944123456');
    expect(file.stores.map((s) => s.hasLocation), [true, false]);
    expect(file.stores.first.city, 'دمشق');
  });

  test('a partner without a store is named after its owner', () async {
    server.respond = (_) => _json(200, {'partnerId': 'p1', 'ownerName': 'خالد', 'status': 'PENDING'});
    final file = await repository.load('p1');
    expect(file.name, 'خالد');
    expect(file.status, PartnerStatus.pending);
    expect(file.contactPhone, isNull);
    expect(file.stores, isEmpty);
  });

  test('employees are read from the partner, with administration\'s stop', () async {
    server.respond = (_) => _json(200, [
      {'userId': 'e1', 'name': 'سامر', 'phone': '0933000111', 'status': 'ACTIVE', 'storeIds': ['s1']},
      {
        'userId': 'e2',
        'name': 'ليلى',
        'status': 'SUSPENDED',
        'suspendedByAdministration': true,
        'administrationReason': 'شكوى',
      },
    ]);
    final staff = await repository.employees('p1');
    expect(server.requests.single.path, '/api/v1/admin/partners/p1/employees');
    expect(staff.map((e) => e.active), [true, false]);
    expect(staff.first.storeCount, 1);
    expect(staff.last.suspendedByAdministration, isTrue);
    expect(staff.last.administrationReason, 'شكوى');
  });

  test('each action goes to its own route with the body the server expects', () async {
    await repository.activate('p1');
    await repository.suspend('p1', ' مخالفة ');
    await repository.reactivate('p1');
    await repository.terminate('p1', ' انتهى العقد ');
    await repository.setDiscount('p1', 12.5);
    await repository.resetPin('p1', '274951');
    await repository.setEmployeeSuspended('p1', 'e1', suspended: true, reason: ' شكوى ');
    await repository.setEmployeeSuspended('p1', 'e1', suspended: false, reason: 'ignored');
    expect(
      [for (final r in server.requests) '${r.method} ${r.path}'],
      [
        'POST /api/v1/admin/partners/p1/activate',
        'PUT /api/v1/admin/partners/p1/status',
        'PUT /api/v1/admin/partners/p1/status',
        'POST /api/v1/admin/partners/p1/termination',
        'PUT /api/v1/admin/partners/p1/discount',
        'PUT /api/v1/admin/partners/p1/pin',
        'PUT /api/v1/admin/partners/p1/employees/e1/status',
        'PUT /api/v1/admin/partners/p1/employees/e1/status',
      ],
    );
    expect(server.requests[1].body, {'status': 'SUSPENDED', 'reason': 'مخالفة'});
    expect(server.requests[2].body, {'status': 'ACTIVE'});
    expect(server.requests[3].body, {'reason': 'انتهى العقد'});
    expect(server.requests[4].body, {'discountPercent': 12.5});
    expect(server.requests[5].body, {'pin': '274951'});
    expect(server.requests[6].body, {'status': 'SUSPENDED', 'reason': 'شكوى'});
    expect(server.requests[7].body, {'status': 'ACTIVE'});
  });

  test('maps the server\'s refusals', () async {
    Future<PartnerFileFailure> reason(int status, String code) {
      server.respond = (_) => _json(status, {'code': code, 'status': status});
      return failureOf(() => repository.suspend('p1', 'سبب'));
    }

    expect(await reason(404, 'PARTNER_NOT_FOUND'), PartnerFileFailure.notFound);
    expect(await reason(404, 'EMPLOYEE_NOT_FOUND'), PartnerFileFailure.notFound);
    expect(await reason(409, 'PARTNER_TERMINATED'), PartnerFileFailure.terminated);
    expect(await reason(409, 'PARTNER_NOT_ACTIVATED'), PartnerFileFailure.notActivated);
    expect(await reason(409, 'PARTNER_NOT_PENDING'), PartnerFileFailure.notPending);
    expect(await reason(400, 'REASON_REQUIRED'), PartnerFileFailure.reasonRequired);
    expect(await reason(400, 'PIN_TOO_WEAK'), PartnerFileFailure.weakPin);
    expect(await reason(400, 'INVALID_DISCOUNT_PRECISION'), PartnerFileFailure.invalidDiscount);
    expect(await reason(400, 'INVALID_REQUEST'), PartnerFileFailure.invalidRequest);
    expect(await reason(403, 'FORBIDDEN'), PartnerFileFailure.forbidden);
    expect(await reason(500, 'BOOM'), PartnerFileFailure.unknown);
  });
}
