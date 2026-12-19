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
import 'package:jovx_flutter_clean/features/notifications/domain/notification_receipt.dart';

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

/// The flat inbox: the account's unread total and its notifications, newest first.
Map<String, Object?> _feed() => {
      'unread': 3,
      'items': (_week()['items'] as List),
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

  /// The weekly route answers the unread counts; the flat one, the inbox.
  ResponseBody inbox(RequestOptions o) =>
      _json(200, o.path.endsWith('/weekly') ? _week() : _feed());

  test('the flat inbox becomes the rows and unread total the screen shows', () async {
    final snapshot = await repository(_Server(inbox)).load();

    final row = snapshot.rows.single;
    expect(row.id, 'jovx:n1');
    expect(row.category, 'support');
    expect(row.priority, 'high');
    expect(row.unread, isTrue);
    expect(row.actionValue, 't1');
    expect(snapshot.unread.total, 3);
  });

  test('loading asks one flat request with its offset and limit, for a member and a family account', () async {
    final member = _Server(inbox);
    final family = _Server(inbox);

    await repository(member).load();
    await repository(family, accessToken: _familyToken).load(offset: 30, limit: 30);

    expect(member.calls, hasLength(1));
    expect(member.calls.single.path, '/api/v1/notifications');
    expect(member.calls.single.queryParameters, {'offset': 0, 'limit': NotificationsRepository.pageSize});
    expect(family.calls, hasLength(1));
    expect(family.calls.single.path, '/api/v1/notifications');
    expect(family.calls.single.queryParameters, {'offset': 30, 'limit': 30});
  });

  test('an empty inbox is no rows and a zero total', () async {
    final server = _Server((o) => _json(200, {'unread': 0, 'items': <Object>[]}));

    final snapshot = await repository(server).load();

    expect(snapshot.rows, isEmpty);
    expect(snapshot.unread.total, 0);
  });

  test('reading, events and the device use the bare id and the server shapes', () async {
    final server = _Server((o) {
      if (o.method == 'POST') return ResponseBody.fromString('', 204);
      return inbox(o);
    });
    final notifications = repository(server);

    await notifications.markRead('jovx:n1');
    await notifications.track(notificationId: 'jovx:n1', eventType: 'destination_opened');
    await notifications.registerDevice(token: 'device', platform: 'android', appVersion: '1.0');

    final paths = server.calls.map((c) => '${c.method} ${c.path}').toList();
    expect(paths, contains('POST /api/v1/notifications/n1/read'));
    expect(paths, contains('POST /api/v1/notifications/n1/events'));
    Map sent(String method, String end) => jsonDecode(
        jsonEncode(server.calls.firstWhere((c) => c.method == method && c.path.endsWith(end)).data)) as Map;
    expect(sent('POST', '/events')['eventType'], 'DESTINATION_OPENED');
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

  group('a purchase notice carries its numbers to the row', () {
    Future<List<dynamic>> rowsOf(List<Map<String, Object?>> notices) async {
      final server = _Server((o) {
        final week = <String, Object?>{'unread': 1};
        week['items'] = [
          for (var i = 0; i < notices.length; i++)
            {
              'id': 'r$i',
              'title': 'Purchase',
              'body': 'Body text',
              'createdAt': '2026-11-25T10:00:00Z',
              'read': false,
              'category': 'SAVINGS',
              'actionType': 'savings',
              'actionValue': '',
              'priority': 'NORMAL',
              ...notices[i],
            },
        ];
        return _json(200, week);
      });
      return (await repository(server).load()).rows;
    }

    test("the buyer's receipt, the holder's notice and a legacy one", () async {
      final rows = await rowsOf([
        {
          'kind': 'SALE_RECEIPT',
          'data': {'saleId': 's1', 'paid': '87500', 'saved': '12500', 'points': '125', 'pointsFor': 'HOLDER'},
        },
        {
          'kind': 'SALE_RECEIPT',
          'data': {'saleId': 's2', 'points': '40', 'pointsFor': 'SELF'},
        },
        {'kind': 'SALE_RECEIPT', 'data': {'saleId': 's3'}},
        {'kind': 'SALE_RECEIPT', 'data': {}},
      ]);

      final buyer = rows[0].receipt as NotificationReceipt;
      expect(rows[0].kind, 'sale_receipt');
      expect(buyer.paid, 87500);
      expect(buyer.saved, 12500);
      expect(buyer.points, 125);
      expect(buyer.pointsFor, NotificationPointsFor.holder);

      final holder = rows[1].receipt as NotificationReceipt;
      expect(holder.paid, isNull);
      expect(holder.saved, isNull);
      expect(holder.points, 40);
      expect(holder.pointsFor, NotificationPointsFor.self);

      expect(rows[2].receipt, isNull);
      expect(rows[3].receipt, isNull);
      expect(rows[3].body, 'Body text', reason: 'the legacy row keeps the server text');
    });

    test('only a purchase notice has numbers, whatever else its data holds', () async {
      final rows = await rowsOf([
        {
          'kind': 'SUPPORT_REPLY',
          'data': {'ticketId': 't1', 'paid': '100', 'points': '5'},
        },
      ]);

      expect(rows.single.receipt, isNull);
      expect(rows.single.ticketId, 't1');
    });
  });
}
