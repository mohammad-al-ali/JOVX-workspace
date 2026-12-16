import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_registration/data/api_partner_registration_repository.dart';
import 'package:jovx_admin_flutter/features/partner_registration/domain/partner_registration.dart';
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
  ResponseBody Function(_Request request) respond = (_) => _empty(204);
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

ResponseBody _empty(int status) => ResponseBody.fromString('', status);
ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);
ResponseBody _error(int status, String code) => _json(status, {'code': code, 'status': status});

const _partner = NewPartner(
  name: ' Bakery ',
  categoryId: 'cat-1',
  phone: '0944123456',
  pin: '483920',
  discountPercent: 12.5,
  cityId: 'city-1',
  addressId: 'addr-1',
  addressDetails: ' second floor ',
);

void main() {
  late _Server server;
  late ApiPartnerRegistrationRepository repository;

  setUp(() {
    server = _Server();
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
    repository = ApiPartnerRegistrationRepository(JovxApi(dio));
  });

  ResponseBody created(_Request r) => r.path.endsWith('/activate')
      ? _empty(204)
      : _json(201, {'partnerId': 'p-1', 'accountId': 'a-1', 'storeId': 's-1', 'status': 'PENDING'});

  Future<PartnerRegistrationFailure> failureOf(Future<Object?> Function() call) async {
    try {
      await call();
    } on PartnerRegistrationException catch (error) {
      return error.reason;
    }
    fail('expected a PartnerRegistrationException');
  }

  test('options reads cities, addresses by city and categories', () async {
    server.respond = (_) => _json(200, {
      'cities': [
        {'id': 'c1', 'name': 'Damascus'},
        {'id': 'c2', 'name': 'Aleppo'},
      ],
      'addresses': [
        {'id': 'a1', 'cityId': 'c1', 'name': 'Mazzeh'},
        {'id': 'a2', 'cityId': 'c2', 'name': 'Azizieh'},
      ],
      'categories': [
        {'id': 'k1', 'name': 'Food'},
      ],
    });
    final options = await repository.options();
    expect(server.requests.single.toString(), 'GET /api/v1/reference-data');
    expect(options.cities.map((c) => c.name), ['Damascus', 'Aleppo']);
    expect(options.addressesOf('c1').map((a) => a.id), ['a1']);
    expect(options.categories.single.id, 'k1');
  });

  test('register creates the partner, then activates it', () async {
    server.respond = created;
    final id = await repository.register(_partner);
    expect(id, 'p-1');
    expect(server.requests.map((r) => r.toString()), ['POST /api/v1/admin/partners', 'POST /api/v1/admin/partners/p-1/activate']);
    final body = server.requests.first.body as Map;
    expect(body['userName'], 'Bakery');
    expect(body['storeName'], 'Bakery');
    expect(body['categoryId'], 'cat-1');
    expect(body['cityId'], 'city-1');
    expect(body['addressId'], 'addr-1');
    expect(body['phone'], '0944123456');
    expect(body['pin'], '483920');
    expect(body['discountPercent'], 12.5);
    expect(body['addressDetails'], 'second floor');
  });

  test('register leaves optional details out when empty', () async {
    server.respond = created;
    await repository.register(
      const NewPartner(name: 'B', categoryId: 'c', phone: '0944123456', pin: '483920', discountPercent: 10, cityId: 'x', addressId: 'y'),
    );
    expect((server.requests.first.body as Map).containsKey('addressDetails'), isFalse);
    expect((server.requests.first.body as Map).containsKey('partnerContactPhone'), isFalse);
  });

  test('register sends the contact phone as typed, trimmed only', () async {
    server.respond = created;
    await repository.register(
      const NewPartner(
        name: 'B',
        categoryId: 'c',
        phone: '0944123456',
        pin: '483920',
        discountPercent: 10,
        cityId: 'x',
        addressId: 'y',
        contactPhone: ' 0955 111 222 ',
      ),
    );
    expect((server.requests.first.body as Map)['partnerContactPhone'], '0955 111 222');
    expect((server.requests.first.body as Map)['phone'], '0944123456');
  });

  test('a blank contact phone is not sent', () async {
    server.respond = created;
    await repository.register(
      const NewPartner(name: 'B', categoryId: 'c', phone: '0944123456', pin: '483920', discountPercent: 10, cityId: 'x', addressId: 'y', contactPhone: '   '),
    );
    expect((server.requests.first.body as Map).containsKey('partnerContactPhone'), isFalse);
  });

  test('a failed activation reports the created partner, and retry activates only', () async {
    server.respond = (r) => r.path.endsWith('/activate') ? _error(503, 'SERVICE_UNAVAILABLE') : created(r);
    PartnerNotActivatedException? failure;
    try {
      await repository.register(_partner);
    } on PartnerNotActivatedException catch (error) {
      failure = error;
    }
    expect(failure, isNotNull);
    expect(failure!.partnerId, 'p-1');
    expect(failure.reason, PartnerRegistrationFailure.unknown);

    server.requests.clear();
    server.respond = (_) => _empty(204);
    await repository.activate('p-1');
    expect(server.requests.map((r) => r.toString()), ['POST /api/v1/admin/partners/p-1/activate']);
  });

  group('create errors', () {
    Future<PartnerRegistrationFailure> create(int status, String code) {
      server.respond = (_) => _error(status, code);
      return failureOf(() => repository.register(_partner));
    }

    test('INVALID_LOCATION_OR_CATEGORY', () async => expect(await create(400, 'INVALID_LOCATION_OR_CATEGORY'), PartnerRegistrationFailure.invalidLocationOrCategory));
    test('PHONE_ALREADY_REGISTERED', () async => expect(await create(409, 'PHONE_ALREADY_REGISTERED'), PartnerRegistrationFailure.phoneTaken));
    test('a taken phone as a plain 409 CONFLICT', () async => expect(await create(409, 'CONFLICT'), PartnerRegistrationFailure.phoneTaken));
    test('INVALID_PHONE_NUMBER', () async => expect(await create(400, 'INVALID_PHONE_NUMBER'), PartnerRegistrationFailure.invalidPhone));
    test('INVALID_DISCOUNT_PRECISION', () async => expect(await create(400, 'INVALID_DISCOUNT_PRECISION'), PartnerRegistrationFailure.invalidDiscount));
    test('validation 400', () async => expect(await create(400, 'INVALID_REQUEST'), PartnerRegistrationFailure.invalidRequest));
    test('403', () async => expect(await create(403, 'FORBIDDEN'), PartnerRegistrationFailure.forbidden));
    test('anything else', () async => expect(await create(500, 'BOOM'), PartnerRegistrationFailure.unknown));

    test('401 with no session left', () async {
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens()..tokens = null)..httpClientAdapter = server;
      final bare = ApiPartnerRegistrationRepository(JovxApi(dio));
      server.respond = (_) => _error(401, 'UNAUTHENTICATED');
      expect(await failureOf(() => bare.register(_partner)), PartnerRegistrationFailure.sessionEnded);
    });

    test('a failed create is not activated', () async {
      await create(409, 'PHONE_ALREADY_REGISTERED');
      expect(server.requests.map((r) => r.toString()), ['POST /api/v1/admin/partners']);
    });

    test('network down', () async {
      server.respond = (_) => throw DioException(requestOptions: RequestOptions(path: '/'), type: DioExceptionType.connectionError);
      expect(await failureOf(() => repository.register(_partner)), PartnerRegistrationFailure.network);
    });
  });
}
