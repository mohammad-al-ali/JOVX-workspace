import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/data/api_partner_ratings_repository.dart';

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

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

/// A member or a family account: both sign in into the member session.
class _Sessions extends SessionStore {
  _Sessions({this.signedIn = true});
  final bool signedIn;

  @override
  Future<StoredSession?> readMember() async =>
      signedIn ? const StoredSession(accessToken: 'a', refreshToken: 'r') : null;
}

(ApiPartnerRatingsRepository, _Server) _api((int, Object) Function(RequestOptions) answer, {bool signedIn = true}) {
  final server = _Server(answer);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;
  return (ApiPartnerRatingsRepository(sessions: _Sessions(signedIn: signedIn), api: spring.JovxApi(dio)), server);
}

Map<String, Object?> _view({int stars = 2, String? reasonId = 'r1', String? reasonLabel = 'الخدمة', bool hidden = false}) =>
    {
      'partnerId': 'p1',
      'stars': stars,
      'reasonId': reasonId,
      'reasonLabel': reasonLabel,
      'hidden': hidden,
      'createdAt': '2026-12-01T08:00:00Z',
      'updatedAt': '2026-12-04T10:30:00Z',
    };

/// The shared client drops null-valued keys from every answer, while the
/// generated rating models still list their nullable fields (`average`,
/// `reasonLabel`, `reasonId`) as required keys. Such an answer is refused with
/// MissingRequiredKeysException until the contract stops requiring them and
/// the client is regenerated; these tests wait for that.
const _nullableFieldsRefused =
    'generated client refuses null average / reasonLabel / reasonId (contract marks them required)';

Matcher _fails(String code) => throwsA(isA<JovxApiException>().having((error) => error.code, 'code', code));

void main() {
  group('public ratings', () {
    test('reads the totals, the distribution and one page', () async {
      final (repository, server) = _api(
        (_) => (
          200,
          {
            'partnerId': 'p1',
            'average': 4.5,
            'count': 2,
            'distribution': [
              for (var stars = 1; stars <= 5; stars++) {'stars': stars, 'count': stars >= 4 ? 1 : 0},
            ],
            'offset': 20,
            'limit': 10,
            'items': [
              {'memberName': 'سارة أحمد', 'stars': 5, 'reasonLabel': 'الجودة', 'updatedAt': '2026-12-04T10:30:00Z'},
              {'memberName': 'علي حسن', 'stars': 4, 'reasonLabel': 'الأسعار', 'updatedAt': '2026-12-03T09:00:00Z'},
            ],
          },
        ),
      );

      final page = await repository.loadRatings('p1', offset: 20, limit: 10);

      final request = server.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/public/partners/p1/ratings');
      expect(request.queryParameters, {'offset': 20, 'limit': 10});
      expect(page.summary.average, 4.5);
      expect(page.summary.count, 2);
      expect([for (var stars = 1; stars <= 5; stars++) page.summary.countFor(stars)], [0, 0, 0, 1, 1]);
      expect(page.items.map((item) => item.memberName), ['سارة أحمد', 'علي حسن']);
      expect(page.items.map((item) => item.stars), [5, 4]);
      expect(page.items.map((item) => item.reasonLabel), ['الجودة', 'الأسعار']);
      // The server's UTC time is shown in the phone's zone.
      expect(page.items.first.updatedAt.isUtc, isFalse);
      expect(page.items.first.updatedAt.toUtc(), DateTime.utc(2026, 12, 4, 10, 30));
    });

    test('a partner nobody rated has no average, and a whole average is read', () async {
      Object? average;
      final (repository, _) = _api(
        (_) => (
          200,
          {
            'partnerId': 'p1',
            'average': average,
            'count': average == null ? 0 : 1,
            'distribution': <Object>[],
            'offset': 0,
            'limit': 20,
            'items': <Object>[],
          },
        ),
      );

      final empty = await repository.loadRatings('p1');
      expect(empty.summary.average, isNull);
      expect(empty.summary.count, 0);
      expect(empty.summary.countFor(5), 0);
      expect(empty.items, isEmpty);

      average = 4;
      expect((await repository.loadRatings('p1')).summary.average, 4.0);
    }, skip: _nullableFieldsRefused);

    test('a rating without a reason has no reason label', () async {
      final (repository, _) = _api(
        (_) => (
          200,
          {
            'partnerId': 'p1',
            'average': 5,
            'count': 1,
            'distribution': [
              {'stars': 5, 'count': 1},
            ],
            'offset': 0,
            'limit': 20,
            'items': [
              {'memberName': 'سارة أحمد', 'stars': 5, 'reasonLabel': null, 'updatedAt': '2026-12-04T10:30:00Z'},
            ],
          },
        ),
      );

      final page = await repository.loadRatings('p1');
      expect(page.summary.average, 5.0);
      expect(page.items.single.reasonLabel, isNull);
    }, skip: _nullableFieldsRefused);

    test('keeps the page size inside what the server accepts', () async {
      final (repository, server) = _api(
        (_) => (
          200,
          {
            'partnerId': 'p1',
            'average': 4,
            'count': 1,
            'distribution': <Object>[],
            'offset': 0,
            'limit': 50,
            'items': <Object>[],
          },
        ),
      );

      await repository.loadRatings('p1', offset: -3, limit: 500);
      await repository.loadRatings('p1', limit: 0);

      expect(server.requests.map((request) => request.queryParameters), [
        {'offset': 0, 'limit': 50},
        {'offset': 0, 'limit': 1},
      ]);
    });

    test('needs no session and reports an unknown partner by its code', () async {
      final (repository, server) = _api(
        (_) => (404, {'code': 'PARTNER_NOT_FOUND', 'status': 404}),
        signedIn: false,
      );

      await expectLater(repository.loadRatings('nope'), _fails('PARTNER_NOT_FOUND'));
      expect(server.requests, hasLength(1));
    });

    test('reads the reasons', () async {
      final (repository, server) = _api(
        (_) => (
          200,
          [
            {'id': 'r1', 'label': 'الخدمة ضعيفة'},
            {'id': 'r2', 'label': 'الأسعار مرتفعة'},
          ],
        ),
        signedIn: false,
      );

      final reasons = await repository.loadReasons();

      expect(server.requests.single.path, '/api/v1/public/rating-reasons');
      expect(reasons.map((reason) => reason.id), ['r1', 'r2']);
      expect(reasons.map((reason) => reason.label), ['الخدمة ضعيفة', 'الأسعار مرتفعة']);
    });
  });

  group('own rating', () {
    test('reads it, with the hidden flag', () async {
      final (repository, server) = _api((_) => (200, _view(hidden: true)));

      final mine = await repository.loadMine('p1');

      expect(server.requests.single.method, 'GET');
      expect(server.requests.single.path, '/api/v1/member/partners/p1/rating');
      expect(mine?.stars, 2);
      expect(mine?.reasonId, 'r1');
      expect(mine?.reasonLabel, 'الخدمة');
      expect(mine?.hidden, isTrue);
      expect(mine?.updatedAt.toUtc(), DateTime.utc(2026, 12, 4, 10, 30));
      expect(mine?.updatedAt.isUtc, isFalse);
    });

    test('is null while the account has not rated the partner', () async {
      final (repository, _) = _api((_) => (404, {'code': 'RATING_NOT_FOUND', 'status': 404}));

      expect(await repository.loadMine('p1'), isNull);
    });

    test('another 404 is a failure, not "no rating"', () async {
      final (repository, _) = _api((_) => (404, {'code': 'PARTNER_NOT_FOUND', 'status': 404}));

      await expectLater(repository.loadMine('p1'), _fails('PARTNER_NOT_FOUND'));
    });

    test('saves the stars with the reason', () async {
      final (repository, server) = _api((_) => (200, _view(stars: 3)));

      final saved = await repository.saveMine('p1', stars: 3, reasonId: 'r1');

      final request = server.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/v1/member/partners/p1/rating');
      expect(request.data, {'stars': 3, 'reasonId': 'r1'});
      expect(saved.stars, 3);
      expect(saved.reasonId, 'r1');
      expect(saved.hidden, isFalse);
    });

    test('saves without a reason by leaving the field out of the request', () async {
      final (repository, server) = _api((_) => (200, _view(stars: 5)));

      await repository.saveMine('p1', stars: 5);

      expect(server.requests.single.data, {'stars': 5});
    });

    test('reads an own rating that has no reason', () async {
      final (repository, _) = _api((_) => (200, _view(stars: 5, reasonId: null, reasonLabel: null)));

      final saved = await repository.saveMine('p1', stars: 5);
      expect(saved.reasonId, isNull);
      expect(saved.reasonLabel, isNull);
      expect((await repository.loadMine('p1'))?.reasonId, isNull);
    }, skip: _nullableFieldsRefused);

    for (final (status, code) in const [
      (400, 'INVALID_STARS'),
      (400, 'REASON_REQUIRED'),
      (400, 'UNKNOWN_REASON'),
      (400, 'INVALID_REQUEST'),
      (404, 'PARTNER_NOT_FOUND'),
      (409, 'PARTNER_NOT_ACTIVE'),
      (429, 'RATE_LIMITED'),
    ]) {
      test('a refused save keeps the server code $code', () async {
        final (repository, _) = _api((_) => (status, {'code': code, 'status': status}));

        await expectLater(repository.saveMine('p1', stars: 2), _fails(code));
      });
    }

    test('without a session nothing is sent and AUTH_REQUIRED is thrown', () async {
      final (repository, server) = _api((_) => (200, _view()), signedIn: false);

      await expectLater(repository.loadMine('p1'), _fails('AUTH_REQUIRED'));
      await expectLater(repository.saveMine('p1', stars: 5), _fails('AUTH_REQUIRED'));
      expect(server.requests, isEmpty);
    });
  });
}
