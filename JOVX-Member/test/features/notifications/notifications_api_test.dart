import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/router/app_shell.dart';
import 'package:jovx_flutter_clean/core/storage/home_swr_cache.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/notifications/data/notifications_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_payload.dart';

class _Sessions extends SessionStore {
  _Sessions([this.accessToken = 'a']);
  final String accessToken;

  @override
  Future<StoredSession?> readMember() async => StoredSession(accessToken: accessToken, refreshToken: 'r');
}

/// A family account's access token: its claims name the FAMILY_MEMBER role.
final _familyToken =
    'h.${base64Url.encode(utf8.encode(jsonEncode({'iss': 'jovx', 'sub': 'f-1', 'role': 'FAMILY_MEMBER'}))).replaceAll('=', '')}.s';

class _Cache extends HomeSwrCache {
  @override
  Future<void> write(String key, Object? data, {StoredSession? session}) async {}
}

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

const _settings = {
  'offers': true,
  'partners': true,
  'prizes': true,
  'store': true,
  'savings': false,
  'orders': true,
  'support': true,
  'quietHours': {'enabled': true, 'start': '22:00', 'end': '08:00'},
};

Map<String, Object?> _week({bool more = true}) => {
      'weekStart': '2026-11-21T00:00:00+03:00',
      'weekEnd': '2026-11-28T00:00:00+03:00',
      'items': [
        {
          'id': 'n1',
          'kind': 'SUPPORT_REPLY',
          'title': 'Reply',
          'body': 'Body',
          'data': {'ticketId': 't1'},
          'createdAt': '2026-11-25T10:00:00Z',
          'read': false,
          'category': 'SUPPORT',
          'actionType': 'support',
          'actionValue': 't1',
          'priority': 'HIGH',
        },
      ],
      'hasMore': more,
      'nextBeforeCreatedAt': more ? '2026-11-25T10:00:00.123456Z' : null,
      'nextBeforeId': more ? 'n1' : null,
      'unread': {'total': 3, 'support': 1, 'store': 0, 'rewards': 0, 'jovx': 2},
    };

void main() {
  NotificationsRepository repository(_Server server, {String accessToken = 'a'}) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    return NotificationsRepository(
      sessions: _Sessions(accessToken),
      homeCache: _Cache(),
      memberApi: spring.JovxApi(dio),
    );
  }

  ResponseBody inbox(RequestOptions o) =>
      o.path.endsWith('/settings') ? _json(200, _settings) : _json(200, _week());

  test('a week becomes the rows, counts, settings and cursor the screen shows', () async {
    final snapshot = await repository(_Server(inbox)).load();

    final row = snapshot.rows.single;
    expect(row.id, 'jovx:n1');
    expect(row.category, 'support');
    expect(row.priority, 'high');
    expect(row.unread, isTrue);
    expect(row.actionValue, 't1');
    expect(snapshot.unread.total, 3);
    expect(snapshot.preferences!.savings, isFalse);
    expect(snapshot.preferences!.membership, isTrue);
    expect(snapshot.nextBeforeDate, '2026-11-25T10:00:00.123456Z');
  });

  test("a family account's inbox loads without the card holder's push settings", () async {
    final server = _Server((o) => o.path.endsWith('/settings')
        ? _json(403, {'code': 'FORBIDDEN', 'status': 403})
        : _json(200, _week()));

    final snapshot = await repository(server, accessToken: _familyToken).load();

    expect(server.calls.map((c) => c.path), isNot(contains(endsWith('/settings'))));
    expect(snapshot.rows, hasLength(1));
    expect(snapshot.preferences!.savings, isTrue, reason: 'the defaults, never saved');
  });

  test('the inbox shows even when the push settings fail', () async {
    final server = _Server((o) => o.path.endsWith('/settings')
        ? _json(500, {'code': 'INTERNAL_ERROR', 'status': 500})
        : _json(200, _week()));

    final snapshot = await repository(server).load();

    expect(snapshot.rows, hasLength(1));
    expect(snapshot.unread.total, 3);
    expect(snapshot.preferences, isNull, reason: 'defaults could be saved over the stored ones');
  });

  test('the cursor is sent back unchanged and a stale one restarts the week', () async {
    final server = _Server((o) {
      if (o.queryParameters['beforeId'] != null) {
        return _json(400, {'code': 'INVALID_CURSOR', 'status': 400});
      }
      return inbox(o);
    });

    final snapshot = await repository(server).load(beforeDate: '2026-11-25T10:00:00.123456Z', beforeId: 'n1');

    final weekly = server.calls.where((c) => c.path.endsWith('/weekly')).toList();
    expect(weekly.first.queryParameters['beforeCreatedAt'], '2026-11-25T10:00:00.123456Z');
    expect(weekly.last.queryParameters.containsKey('beforeId'), isFalse);
    expect(snapshot.rows, hasLength(1));
  });

  test('reading, events and settings use the bare id and the server shapes', () async {
    final server = _Server((o) {
      if (o.method == 'POST') return ResponseBody.fromString('', 204);
      return inbox(o);
    });
    final notifications = repository(server);

    await notifications.markRead('jovx:n1');
    await notifications.track(notificationId: 'jovx:n1', eventType: 'destination_opened');
    final preferences = (await notifications.load()).preferences!;
    await notifications.savePreferences(preferences.copyWith(offers: false));
    await notifications.registerDevice(token: 'device', platform: 'android', appVersion: '1.0');

    final paths = server.calls.map((c) => '${c.method} ${c.path}').toList();
    expect(paths, contains('POST /api/v1/notifications/n1/read'));
    expect(paths, contains('POST /api/v1/notifications/n1/events'));
    Map sent(String method, String end) => jsonDecode(
        jsonEncode(server.calls.firstWhere((c) => c.method == method && c.path.endsWith(end)).data)) as Map;
    expect(sent('POST', '/events')['eventType'], 'DESTINATION_OPENED');
    expect(sent('PUT', '/settings')['offers'], false);
    expect(sent('PUT', '/settings')['quietHours'], {'enabled': true, 'start': '22:00', 'end': '08:00'});
    expect(sent('PUT', '/devices/token')['platform'], 'ANDROID');
  });

  test('a notification counts as read even when the new count cannot be fetched', () async {
    final server = _Server((o) => o.method == 'POST'
        ? ResponseBody.fromString('', 204)
        : _json(503, {'code': 'UNAVAILABLE', 'status': 503}));

    expect(await repository(server).markRead('jovx:n1'), isNull);
    expect(server.calls.first.path, '/api/v1/notifications/n1/read');
  });

  test('marking read returns the new counts, and fails when the server refuses it', () async {
    expect((await repository(_Server((o) => o.method == 'POST'
            ? ResponseBody.fromString('', 204)
            : inbox(o))).markRead('jovx:n1'))!.total, 3);

    await expectLater(
      repository(_Server((_) => _json(404, {'code': 'NOTIFICATION_NOT_FOUND', 'status': 404}))).markRead('jovx:n1'),
      throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'NOTIFICATION_NOT_FOUND')),
    );
  });

  test('the important channel follows priority, kind and the older lowercase categories', () {
    for (final data in <Map<String, dynamic>>[
      {'priority': 'HIGH'},
      {'priority': 'critical'},
      {'kind': 'ORDER_STATUS'},
      {'kind': 'reward_won'},
      {'category': 'orders'},
      {'category': 'prizes'},
      {'category': 'account'},
    ]) {
      expect(isImportantNotificationPayload(data), isTrue, reason: '$data');
    }
    for (final data in <Map<String, dynamic>>[
      {},
      {'category': 'ORDERS'},
      {'category': 'PRIZES', 'priority': 'NORMAL'},
      {'category': 'ACCOUNT'},
      {'category': 'offers'},
    ]) {
      expect(isImportantNotificationPayload(data), isFalse, reason: '$data');
    }
  });

  test('camelCase push data routes like the older names', () {
    final data = normalizeNotificationPayload(
        {'actionType': 'support', 'actionValue': 't1', 'notificationId': 'n1'});

    expect(data['action_type'], 'support');
    expect(data['action_value'], 't1');
    expect(data['notification_id'], 'n1');
    expect(jovxShellTabForNotificationPayload({'actionType': 'store'}), 2);
    // "Watch and earn" is hidden (owner, 2026-12-14): its push actions select
    // no tab.
    for (final action in ['watch', 'watch_earn', 'rewarded', 'rewarded_watch']) {
      expect(
        jovxShellTabForNotificationPayload({'actionType': action}),
        isNull,
        reason: action,
      );
    }
  });
}
