import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/data/api_partner_own_ratings_repository.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async {
    requests.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A server that cannot be reached.
class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async =>
      throw DioException.connectionError(requestOptions: options, reason: 'offline');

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

ApiPartnerOwnRatingsRepository _repository(HttpClientAdapter adapter) {
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = adapter;
  return ApiPartnerOwnRatingsRepository(api: spring.JovxApi(dio));
}

Map<String, Object?> _page({Object? average, int count = 0, List<Object> items = const []}) => {
      'partnerId': 'p1',
      'average': average,
      'count': count,
      'distribution': [
        for (var stars = 1; stars <= 5; stars++) {'stars': stars, 'count': stars == 5 ? count : 0},
      ],
      'offset': 0,
      'limit': 20,
      'items': items,
    };

Matcher _fails(String code, {int? status}) => throwsA(
      isA<JovxApiException>()
          .having((error) => error.code, 'code', code)
          .having((error) => error.status, 'status', status),
    );

void main() {
  test('reads the totals, the distribution and one page from the partner route', () async {
    final server = _Server(
      (_) => (
        200,
        _page(
          average: 5,
          count: 2,
          items: [
            {'memberName': 'سارة أحمد', 'stars': 5, 'reasonLabel': 'الجودة', 'updatedAt': '2026-12-04T10:30:00Z'},
            {'memberName': 'علي حسن', 'stars': 5, 'reasonLabel': null, 'updatedAt': '2026-12-03T09:00:00Z'},
          ],
        ),
      ),
    );

    final page = await _repository(server).loadOwnRatings(offset: 20, limit: 10);

    final request = server.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/api/v1/partner/ratings');
    expect(request.queryParameters, {'offset': 20, 'limit': 10});
    expect(page.summary.average, 5.0);
    expect(page.summary.count, 2);
    expect([for (var stars = 1; stars <= 5; stars++) page.summary.countFor(stars)], [0, 0, 0, 0, 2]);
    expect(page.items.map((item) => item.memberName), ['سارة أحمد', 'علي حسن']);
    expect(page.items.map((item) => item.reasonLabel), ['الجودة', null]);
    expect(page.items.first.updatedAt.isUtc, isFalse);
    expect(page.items.first.updatedAt.toUtc(), DateTime.utc(2026, 12, 4, 10, 30));
  });

  test('a partner nobody rated has no average and no items', () async {
    final page = await _repository(_Server((_) => (200, _page()))).loadOwnRatings();

    expect(page.summary.average, isNull);
    expect(page.summary.count, 0);
    expect(page.items, isEmpty);
  });

  test('keeps offset and page size inside what the server accepts', () async {
    final server = _Server((_) => (200, _page()));
    final repository = _repository(server);

    await repository.loadOwnRatings(offset: -5, limit: 0);
    await repository.loadOwnRatings(offset: 20000, limit: 500);

    expect(server.requests.map((request) => request.queryParameters), [
      {'offset': 0, 'limit': 1},
      {'offset': 10000, 'limit': 50},
    ]);
  });

  test('401 is AUTH_REQUIRED', () async {
    final repository = _repository(_Server((_) => (401, {'code': 'UNAUTHENTICATED', 'message': 'x'})));

    await expectLater(repository.loadOwnRatings(), _fails('AUTH_REQUIRED', status: 401));
  });

  test('403 keeps its status', () async {
    final repository = _repository(_Server((_) => (403, {'code': 'FORBIDDEN', 'message': 'x'})));

    await expectLater(repository.loadOwnRatings(), _fails('FORBIDDEN', status: 403));
  });

  test('an unknown partner keeps the server code', () async {
    final repository = _repository(_Server((_) => (404, {'code': 'PARTNER_NOT_FOUND', 'message': 'x'})));

    await expectLater(repository.loadOwnRatings(), _fails('PARTNER_NOT_FOUND', status: 404));
  });

  test('no connection is NETWORK_ERROR', () async {
    await expectLater(_repository(_Offline()).loadOwnRatings(), _fails('NETWORK_ERROR'));
  });
}
