import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/support/data/support_repository.dart';

class _Sessions extends SessionStore {
  @override
  Future<StoredSession?> readMember() async => StoredSession(accessToken: 'a', refreshToken: 'r');
}

class _PartnerSessions extends SessionStore {
  @override
  Future<StoredSession?> readMember() async => null;

  @override
  Future<StoredSession?> readPartner() async => StoredSession(accessToken: 'p', refreshToken: 'r');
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

const _time = '2026-11-20T10:00:00Z';

Map<String, Object?> _ticket([String status = 'WAITING_MEMBER']) => {
      'id': 't1',
      'subject': 'Discount',
      'status': status,
      'createdAt': _time,
      'updatedAt': _time,
      'lastMessageAt': _time,
      'closedAt': null,
      'unreadCount': 1,
    };

Map<String, Object?> _message(String id, String sender) => {
      'id': id,
      'senderType': sender,
      'body': id,
      'createdAt': _time,
      'readByMemberAt': null,
      'readByAdminAt': null,
    };

void main() {
  SupportRepository repository(_Server server) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    return SupportRepository(sessions: _Sessions(), memberApi: spring.JovxApi(dio));
  }

  test('the list keeps the status words the screen shows', () async {
    final rows = await repository(_Server((_) => _json(200, [_ticket()]))).list();

    expect(rows.single.status, 'waiting_member');
    expect(rows.single.unreadCount, 1);
  });

  test('opening a conversation reads older pages and marks the newest message read', () async {
    final server = _Server((o) {
      if (o.method == 'POST') return ResponseBody.fromString('', 204);
      final older = o.queryParameters['before'] != null;
      return _json(200, {
        'ticket': _ticket(),
        'messages': older ? [_message('m1', 'MEMBER')] : [_message('m2', 'SUPPORT')],
        'hasMore': !older,
      });
    });

    final details = await repository(server).ticket('t1');

    expect(details.messages.map((m) => m.id), ['m1', 'm2']);
    expect(details.messages.first.fromMember, isTrue);
    expect(details.messages.last.fromAdmin, isTrue);
    expect(server.calls.last.path, '/api/v1/member/support/tickets/t1/read');
    expect(server.calls.last.queryParameters['upToMessageId'], 'm2');
  });

  test('repeating a send after an unknown outcome reuses the request id', () async {
    var fail = true;
    final server = _Server((o) {
      if (fail) throw DioException.receiveTimeout(timeout: Duration.zero, requestOptions: o);
      return _json(200, {'ticket': _ticket('WAITING_SUPPORT'), 'message': _message('m3', 'MEMBER')});
    });
    final support = repository(server);
    String requestId(int call) => (jsonDecode(jsonEncode(server.calls[call].data)) as Map)['requestId'] as String;

    await expectLater(
      support.send(ticketId: 't1', body: 'hello'),
      throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'NETWORK_TIMEOUT')),
    );
    fail = false;
    await support.send(ticketId: 't1', body: 'hello');
    await support.send(ticketId: 't1', body: 'hello');

    expect(requestId(1), requestId(0));
    expect(requestId(2), isNot(requestId(1)));
    expect(requestId(0), matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
  });

  test('the partner reads and answers his own conversations, with no member session', () async {
    final server = _Server((o) => o.method == 'GET'
        ? _json(200, [_ticket()])
        : _json(200, {'ticket': _ticket('WAITING_SUPPORT'), 'message': _message('m3', 'MEMBER')}));
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    final support = SupportRepository.partner(sessions: _PartnerSessions(), partnerApi: spring.JovxApi(dio));

    expect((await support.list()).single.id, 't1');
    await support.send(ticketId: 't1', body: 'hello');

    expect(server.calls.map((c) => c.path), [
      '/api/v1/partner/support/tickets',
      startsWith('/api/v1/partner/support/tickets/t1/'),
    ]);
  });

  test('a refusal surfaces the server code', () async {
    final server = _Server((_) => _json(409, {'code': 'SUPPORT_TICKET_LIMIT_REACHED', 'status': 409}));

    await expectLater(
      repository(server).create(subject: 's', body: 'b'),
      throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'SUPPORT_TICKET_LIMIT_REACHED')),
    );
  });
}
