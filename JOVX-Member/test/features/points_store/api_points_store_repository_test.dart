import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/points_store/data/api_points_store_repository.dart';
import 'package:jovx_flutter_clean/features/points_store/domain/points_store_repository.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async {
    requests.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

class _Member extends SessionStore {
  @override
  Future<StoredSession?> readMember() async => const StoredSession(accessToken: 'a', refreshToken: 'r');
}

class _Visitor extends SessionStore {
  @override
  Future<StoredSession?> readMember() async => null;
}

(ApiPointsStoreRepository, _Server) _api(
  (int, Object) Function(RequestOptions) answer, {
  SessionStore? sessions,
}) {
  final server = _Server(answer);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;
  return (ApiPointsStoreRepository(sessions: sessions ?? _Member(), api: spring.JovxApi(dio)), server);
}

Map<String, Object?> _view(String status, {String? reason}) => {
      'id': 'r1',
      'status': status,
      'productId': 'p1',
      'productName': 'سماعة',
      'imageUrl': null,
      'pointsPaid': 500,
      'pickupPlace': 'فرع دمشق',
      'reservedAt': '2026-12-20T07:00:00Z',
      'lastDay': '2027-03-20',
      'expiresAt': '2027-03-20T20:59:59Z',
      'cancelReason': reason,
    };

Map<String, Object?> _error(String code, [String message = 'x']) => {'code': code, 'message': message};

Future<JovxApiException> _refusal(Future<void> Function() call) async {
  try {
    await call();
  } on JovxApiException catch (e) {
    return e;
  }
  fail('no refusal');
}

void main() {
  test('the product list is read without a session and a picture path is made absolute', () async {
    final (repo, server) = _api(
      (_) => (200, {
            'items': [
              {
                'id': 'p1',
                'name': 'سماعة',
                'imageUrl': '/api/v1/public/images/rewards/p1/a.webp',
                'pointsPrice': 500,
                'pickupPlace': 'فرع دمشق',
                'pickupMonths': 3,
              },
              {'id': 'p2', 'name': 'كوب', 'imageUrl': null, 'pointsPrice': 90, 'pickupPlace': 'المكتب', 'pickupMonths': 1},
            ],
            'total': 5,
            'offset': 0,
            'limit': 2,
          }),
      sessions: _Visitor(),
    );
    final page = await repo.products(limit: 2);
    final request = server.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/api/v1/public/rewards/products');
    expect(request.queryParameters, {'offset': 0, 'limit': 2});
    expect(page.hasMore, isTrue);
    expect(page.items.first.pointsPrice, 500);
    expect(page.items.first.pickupMonths, 3);
    expect(page.items.first.imageUrl, endsWith('/api/v1/public/images/rewards/p1/a.webp'));
    expect(page.items.first.imageUrl, startsWith('http'));
    expect(page.items.last.imageUrl, isEmpty, reason: 'no picture: the screen shows its placeholder');
  });

  test('the last page has no more', () async {
    final (repo, _) = _api((_) => (200, {'items': [], 'total': 0, 'offset': 0, 'limit': 20}));
    final page = await repo.products();
    expect(page.items, isEmpty);
    expect(page.hasMore, isFalse);
  });

  test('a reservation posts the request id and the product and reads the frozen fields', () async {
    final (repo, server) = _api((_) => (201, _view('READY')));
    final r = await repo.reserve(requestId: '11111111-1111-4111-8111-111111111111', productId: 'p1');
    final request = server.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/member/rewards/reservations');
    final body = request.data is String ? jsonDecode(request.data as String) : request.data;
    expect(body, {'requestId': '11111111-1111-4111-8111-111111111111', 'productId': 'p1'});
    expect(r.status, RewardReservationStatus.ready);
    expect(r.productName, 'سماعة');
    expect(r.pointsPaid, 500);
    expect(r.pickupPlace, 'فرع دمشق');
    expect(r.lastDay, DateTime.utc(2027, 3, 20));
    expect(r.reservedAt, DateTime.utc(2026, 12, 20, 7));
    expect(r.reservedAt.isUtc, isTrue, reason: 'shown in Damascus time by the screen, not the phone zone');
    expect(r.cancelReason, isNull);
  });

  test('a visitor with no session never reaches the server to reserve or list', () async {
    final (repo, server) = _api((_) => (200, {}), sessions: _Visitor());
    final reserve = await _refusal(() => repo.reserve(requestId: 'a', productId: 'p1'));
    final list = await _refusal(() => repo.myReservations());
    expect(reserve.code, 'AUTH_REQUIRED');
    expect(list.code, 'AUTH_REQUIRED');
    expect(server.requests, isEmpty);
  });

  test('reservations are read with paging and every state is mapped, with the cancel reason', () async {
    final (repo, server) = _api(
      (_) => (200, {
            'items': [
              _view('CANCELLED', reason: ' بيانات خاطئة '),
              _view('DELIVERED'),
              _view('EXPIRED'),
              _view('READY'),
              _view('SOMETHING_NEW'),
            ],
            'total': 9,
            'offset': 20,
            'limit': 20,
          }),
    );
    final page = await repo.myReservations(offset: 20);
    expect(server.requests.single.path, '/api/v1/member/rewards/reservations');
    expect(server.requests.single.queryParameters, {'offset': 20, 'limit': 20});
    expect(page.items.map((r) => r.status), [
      RewardReservationStatus.cancelled,
      RewardReservationStatus.delivered,
      RewardReservationStatus.expired,
      RewardReservationStatus.ready,
      RewardReservationStatus.unknown,
    ]);
    expect(page.items.first.cancelReason, 'بيانات خاطئة');
    expect(page.hasMore, isFalse, reason: 'the rows read reach the total');
  });

  group('the server refusals keep their code', () {
    const refusals = <(int, String)>[
      (403, 'REWARD_FAMILY_NOT_ALLOWED'),
      (404, 'REWARD_PRODUCT_NOT_FOUND'),
      (409, 'REWARD_OUT_OF_STOCK'),
      (409, 'INSUFFICIENT_POINTS'),
      (409, 'MEMBERSHIP_EXPIRED'),
      (409, 'CARD_NOT_ACTIVE'),
      (409, 'REQUEST_ID_REUSED'),
    ];
    for (final (status, code) in refusals) {
      test(code, () async {
        final (repo, _) = _api((_) => (status, _error(code)));
        final e = await _refusal(() => repo.reserve(requestId: 'a', productId: 'p1'));
        expect(e.code, code);
        expect(e.status, status);
      });
    }

    test('INVALID_QUERY and INVALID_REWARD_STATUS on the lists', () async {
      final (repo, _) = _api((o) => (400, _error(o.path.contains('member') ? 'INVALID_REWARD_STATUS' : 'INVALID_QUERY')));
      expect((await _refusal(() => repo.products())).code, 'INVALID_QUERY');
      expect((await _refusal(() => repo.myReservations())).code, 'INVALID_REWARD_STATUS');
    });
  });
}
