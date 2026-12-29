import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/support/data/api_admin_support_repository.dart';
import 'package:jovx_admin_flutter/features/support/domain/support.dart';
import 'package:jovx_admin_flutter/features/support/presentation/support_strings.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Request {
  _Request(this.method, this.uri, this.body);
  final String method;
  final Uri uri;
  final Object? body;

  @override
  String toString() => '$method ${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
}

class _Server implements HttpClientAdapter {
  ResponseBody Function(_Request request) respond = (_) => _json(200, const <Object?>[]);
  final requests = <_Request>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    final bytes = <int>[];
    if (body != null) {
      await for (final chunk in body) {
        bytes.addAll(chunk);
      }
    }
    final request = _Request(options.method, options.uri, bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes)));
    requests.add(request);
    return respond(request);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

ResponseBody _error(int status, String code) => _json(status, {'code': code, 'status': status});

const _base = '/api/v1/admin/support/tickets';

/// A ticket the way the server writes it: absent values are explicit nulls.
Map<String, Object?> _ticket({String id = 't1', String status = 'WAITING_SUPPORT', String? memberName = 'Sara', String customer = 'MEMBER'}) => {
  'id': id,
  'subject': 'Card not working',
  'status': status,
  'createdAt': '2026-12-01T09:00:00Z',
  'updatedAt': '2026-12-01T10:00:00Z',
  'lastMessageAt': '2026-12-01T10:00:00Z',
  'closedAt': status == 'CLOSED' ? '2026-12-02T10:00:00Z' : null,
  'memberId': 'm1',
  'memberNumber': 'J-100',
  'memberName': memberName,
  'customerType': customer,
  'memberPhone': '  ',
};

Map<String, Object?> _message(String id, String sender) => {
  'id': id,
  'senderType': sender,
  'body': 'text $id',
  'createdAt': '2026-12-01T09:00:00Z',
  'readByMemberAt': null,
  'readByAdminAt': null,
};

void main() {
  late _Server server;
  late ApiAdminSupportRepository repository;
  var ids = 0;

  setUp(() {
    server = _Server();
    ids = 0;
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    repository = ApiAdminSupportRepository(api: JovxApi(dio), newRequestId: () => 'req-${++ids}');
  });

  Future<SupportFailureKind> failureOf(Future<Object?> Function() call) async {
    try {
      await call();
    } on SupportFailure catch (failure) {
      return failure.kind;
    }
    fail('expected a SupportFailure');
  }

  test('a partner ticket is told apart from a member ticket', () async {
    server.respond = (_) => _json(200, [
      {..._ticket(memberName: 'Amal Store', customer: 'PARTNER'), 'memberNumber': null, 'unreadCount': 0},
      {..._ticket(id: 't2'), 'unreadCount': 0},
    ]);

    final tickets = await repository.listTickets();

    expect(tickets.map((t) => t.member.partner), [true, false]);
    expect(const SupportStrings().owner(tickets.first.member), 'شريك · Amal Store');
    expect(const SupportStrings().owner(tickets.last.member), 'Sara');
  });

  test('listTickets sends the server status word and reads each line', () async {
    server.respond = (_) => _json(200, [
      {..._ticket(), 'unreadCount': 2},
    ]);

    final tickets = await repository.listTickets(status: SupportTicketStatus.waitingMember, limit: 20, offset: 40);

    expect(server.requests.single.toString(), 'GET $_base?status=WAITING_MEMBER&limit=20&offset=40');
    final ticket = tickets.single;
    expect(ticket.id, 't1');
    expect(ticket.status, SupportTicketStatus.waitingSupport);
    expect(ticket.unreadCount, 2);
    expect(ticket.member.name, 'Sara');
    expect(ticket.member.phone, isNull, reason: 'a blank phone is shown as missing');
  });

  test('listTickets without a status lists every ticket', () async {
    await repository.listTickets();
    expect(server.requests.single.uri.queryParameters.containsKey('status'), isFalse);
  });

  test('readTicket reads the conversation oldest first and tells the sides apart', () async {
    server.respond = (_) => _json(200, {
      'ticket': _ticket(status: 'CLOSED', memberName: null),
      'messages': [_message('a', 'MEMBER'), _message('b', 'SUPPORT')],
      'hasMore': true,
    });

    final conversation = await repository.readTicket('t1');

    expect(server.requests.single.toString(), 'GET $_base/t1?limit=100');
    expect(conversation.ticket.isClosed, isTrue);
    expect(conversation.ticket.closedAt, isNotNull);
    expect(conversation.ticket.member.name, isNull);
    expect(conversation.messages.map((m) => m.fromSupport), [false, true]);
    expect(conversation.hasMore, isTrue);
  });

  test('reply posts the trimmed text with a request id', () async {
    server.respond = (_) =>
        _json(201, {'ticket': _ticket(status: 'WAITING_MEMBER'), 'message': _message('c', 'SUPPORT')});

    final ticket = await repository.reply('t1', '  Fixed now  ');

    final request = server.requests.single;
    expect(request.toString(), 'POST $_base/t1/messages');
    expect(request.body, {'requestId': 'req-1', 'body': 'Fixed now'});
    expect(ticket.status, SupportTicketStatus.waitingMember);
  });

  test('a reply that got no answer is sent again with the same request id', () async {
    server.respond = (_) =>
        throw DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionError);
    expect(await failureOf(() => repository.reply('t1', 'Fixed')), SupportFailureKind.network);

    server.respond = (_) =>
        _json(201, {'ticket': _ticket(status: 'WAITING_MEMBER'), 'message': _message('c', 'SUPPORT')});
    await repository.reply('t1', 'Fixed');
    await repository.reply('t1', 'Fixed');

    expect([for (final r in server.requests) (r.body as Map)['requestId']], ['req-1', 'req-1', 'req-2']);
  });

  test('a refused reply is final: the next one gets a new request id', () async {
    server.respond = (_) => _error(409, 'SUPPORT_TICKET_CLOSED');
    expect(await failureOf(() => repository.reply('t1', 'Fixed')), SupportFailureKind.ticketClosed);
    await failureOf(() => repository.reply('t1', 'Fixed'));

    expect([for (final r in server.requests) (r.body as Map)['requestId']], ['req-1', 'req-2']);
  });

  test('markRead, close and reopen call their own endpoints', () async {
    server.respond = (request) => request.uri.path.endsWith('/read')
        ? ResponseBody.fromString('', 204)
        : _json(200, _ticket(status: request.uri.path.endsWith('/closure') ? 'CLOSED' : 'WAITING_SUPPORT'));

    await repository.markRead('t1', upToMessageId: 'b');
    final closed = await repository.close('t1');
    final reopened = await repository.reopen('t1');

    expect(server.requests.map((r) => r.toString()), [
      'POST $_base/t1/read?upToMessageId=b',
      'POST $_base/t1/closure',
      'POST $_base/t1/reopening',
    ]);
    expect(closed.isClosed, isTrue);
    expect(reopened.isClosed, isFalse);
  });

  test('server errors become support failures', () async {
    server.respond = (_) => _error(404, 'SUPPORT_TICKET_NOT_FOUND');
    expect(await failureOf(() => repository.readTicket('x')), SupportFailureKind.ticketNotFound);

    server.respond = (_) => _error(409, 'SUPPORT_TICKET_LIMIT_REACHED');
    expect(await failureOf(() => repository.reopen('t1')), SupportFailureKind.ticketLimitReached);

    server.respond = (_) => _error(403, 'FORBIDDEN');
    expect(await failureOf(() => repository.listTickets()), SupportFailureKind.forbidden);

    server.respond = (_) => _json(200, {'unexpected': true});
    expect(await failureOf(() => repository.readTicket('t1')), SupportFailureKind.unknown);
  });

  test('an unknown status is shown as waiting for support, never as closed', () {
    expect(SupportTicketStatus.fromWire('ESCALATED'), SupportTicketStatus.waitingSupport);
    expect(SupportTicketStatus.fromKey('closed'), SupportTicketStatus.closed);
    expect(SupportTicketStatus.fromKey(''), isNull);
  });
}
