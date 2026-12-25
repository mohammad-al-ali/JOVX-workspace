import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_store/data/api_partner_store_repository.dart';
import 'package:jovx_admin_flutter/features/partner_store/domain/partner_store.dart';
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

const _stored = ManagedStore(
  id: 's1',
  name: 'محمصة الحارة',
  categoryId: 'k1',
  cityId: 'c1',
  addressId: 'a1',
  latitude: 33.5,
  longitude: 36.3,
);

void main() {
  late _Server server;
  late ApiPartnerStoreRepository repository;

  setUp(() {
    server = _Server();
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
    repository = ApiPartnerStoreRepository(JovxApi(dio));
  });

  Future<PartnerStoreFailure> failureOf(Future<Object?> Function() call) async {
    try {
      await call();
    } on PartnerStoreException catch (error) {
      return error.reason;
    }
    fail('expected a PartnerStoreException');
  }

  test('load picks the store out of the partner detail, hours as HH:mm', () async {
    server.respond = (_) => _json(200, {
      'partnerId': 'p1',
      'stores': [
        {'id': 's0', 'name': 'آخر'},
        {
          'id': 's1',
          'name': ' محمصة الحارة ',
          'categoryId': 'k1',
          'categoryName': 'الطعام',
          'cityId': 'c1',
          'cityName': 'دمشق',
          'addressId': 'a1',
          'addressName': 'المزة',
          'contactPhone': '0944123456',
          'latitude': 33.5,
          'longitude': 36.3,
          'instagramUrl': 'https://www.instagram.com/hara',
          'status': 'SUSPENDED',
          'hours': [
            {'weekday': 7, 'closed': true},
            {'weekday': 1, 'closed': false, 'opensAt': '09:00:00', 'closesAt': '21:30:00'},
          ],
        },
      ],
    });
    final store = await repository.load('p1', 's1');
    expect(server.requests.single.path, '/api/v1/admin/partners/p1');
    expect(store.name, 'محمصة الحارة');
    expect(store.suspended, isTrue);
    expect(store.hasLocation, isTrue);
    expect(store.instagramUrl, 'https://www.instagram.com/hara');
    expect(store.hours.map((d) => d.weekday), [1, 7]);
    expect(store.hours.first.opensAt, '09:00');
    expect(store.hours.first.closesAt, '21:30');
    expect(store.hours.last.closed, isTrue);
  });

  test('a store the partner no longer has is notFound', () async {
    server.respond = (_) => _json(200, {'partnerId': 'p1', 'stores': <Object>[]});
    expect(await failureOf(() => repository.load('p1', 's1')), PartnerStoreFailure.notFound);
  });

  test('save keeps the map point, drops blanks and sends links as typed', () async {
    await repository.save(
      'p1',
      _stored,
      const StoreEdit(
        name: ' محمصة الحي ',
        categoryId: 'k2',
        cityId: 'c2',
        addressId: 'a3',
        addressDetails: '  ',
        contactPhone: ' 0955111222 ',
        instagramUrl: ' https://www.instagram.com/hay ',
      ),
    );
    final request = server.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/api/v1/admin/partners/p1/stores/s1');
    expect(request.body, {
      'name': 'محمصة الحي',
      'categoryId': 'k2',
      'cityId': 'c2',
      'addressId': 'a3',
      'contactPhone': '0955111222',
      'latitude': 33.5,
      'longitude': 36.3,
      'instagramUrl': 'https://www.instagram.com/hay',
      // An empty link clears the stored one.
      'facebookUrl': '',
      'websiteUrl': '',
    });
  });

  test('the store state and the week go to their own routes', () async {
    await repository.setSuspended('p1', 's1', suspended: true);
    await repository.setSuspended('p1', 's1', suspended: false);
    await repository.setHours('p1', 's1', [
      const StoreDay(1, opensAt: '09:00', closesAt: '21:00'),
      const StoreDay.closed(2),
    ]);
    expect(
      [for (final r in server.requests) '${r.method} ${r.path}'],
      [
        'PUT /api/v1/admin/partners/p1/stores/s1/status',
        'PUT /api/v1/admin/partners/p1/stores/s1/status',
        'PUT /api/v1/admin/partners/p1/stores/s1/hours',
      ],
    );
    expect(server.requests[0].body, {'status': 'SUSPENDED'});
    expect(server.requests[1].body, {'status': 'ACTIVE'});
    expect(server.requests[2].body, {
      'days': [
        {'weekday': 1, 'closed': false, 'opensAt': '09:00', 'closesAt': '21:00'},
        {'weekday': 2, 'closed': true},
      ],
    });
  });

  test('maps the server\'s refusals', () async {
    Future<PartnerStoreFailure> reason(int status, String code) {
      server.respond = (_) => _json(status, {'code': code, 'status': status});
      return failureOf(() => repository.setSuspended('p1', 's1', suspended: true));
    }

    expect(await reason(404, 'STORE_NOT_FOUND'), PartnerStoreFailure.notFound);
    expect(await reason(404, 'PARTNER_NOT_FOUND'), PartnerStoreFailure.notFound);
    expect(await reason(409, 'STORE_PENDING_ACTIVATION'), PartnerStoreFailure.pendingActivation);
    expect(await reason(400, 'INVALID_STORE_NAME'), PartnerStoreFailure.invalidName);
    expect(await reason(400, 'INVALID_LOCATION_OR_CATEGORY'), PartnerStoreFailure.invalidLocationOrCategory);
    expect(await reason(400, 'INVALID_INSTAGRAM_URL'), PartnerStoreFailure.invalidInstagram);
    expect(await reason(400, 'INVALID_FACEBOOK_URL'), PartnerStoreFailure.invalidFacebook);
    expect(await reason(400, 'INVALID_WEBSITE_URL'), PartnerStoreFailure.invalidWebsite);
    expect(await reason(400, 'INVALID_STORE_HOURS'), PartnerStoreFailure.invalidHours);
    expect(await reason(400, 'INVALID_REQUEST'), PartnerStoreFailure.invalidRequest);
    expect(await reason(403, 'FORBIDDEN'), PartnerStoreFailure.forbidden);
    expect(await reason(500, 'BOOM'), PartnerStoreFailure.unknown);
  });
}
