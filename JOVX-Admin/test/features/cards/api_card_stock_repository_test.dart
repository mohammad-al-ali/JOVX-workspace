import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/cards/data/api_card_stock_repository.dart';
import 'package:jovx_admin_flutter/features/cards/domain/card_stock.dart';
import 'package:jovx_api_client/jovx_api_client.dart'
    show AuthTokens, JovxApi, TokenStore, createJovxDio;

class _Request {
  _Request(this.line, this.body);
  final String line;
  final Object? body;
}

class _Server implements HttpClientAdapter {
  ResponseBody Function(_Request request) respond = (_) =>
      _json(200, {'counts': {}, 'cards': []});
  final requests = <_Request>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    final bytes = <int>[];
    if (body != null) {
      await for (final chunk in body) {
        bytes.addAll(chunk);
      }
    }
    final query = options.uri.query;
    final request = _Request(
      '${options.method} ${options.uri.path}${query.isEmpty ? '' : '?$query'}',
      bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes)),
    );
    requests.add(request);
    return respond(request);
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens implements TokenStore {
  AuthTokens? tokens = const AuthTokens(
    accessToken: 'access',
    refreshToken: 'refresh',
  );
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
ResponseBody _error(int status, String code) =>
    _json(status, {'code': code, 'status': status});

void main() {
  late _Server server;
  late ApiCardStockRepository repository;

  setUp(() {
    server = _Server();
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())
      ..httpClientAdapter = server;
    repository = ApiCardStockRepository(JovxApi(dio));
  });

  Future<CardStockFailure> failureOf(Future<Object?> Function() call) async {
    try {
      await call();
    } on CardStockException catch (error) {
      return error.reason;
    }
    fail('expected a CardStockException');
  }

  test('stock reads the counts and the cards', () async {
    server.respond = (_) => _json(200, {
      'counts': {'IN_STOCK': 12, 'ASSIGNED': 3, 'SUSPENDED': 1},
      'cards': [
        {
          'id': 'c-1',
          'code': 'JOVX-000123',
          'batchLabel': ' Batch 7 ',
          'status': 'ASSIGNED',
          'memberId': 'm-1',
          'registeredAt': '2026-12-01T10:00:00Z',
          'assignedAt': '2026-12-08T10:00:00Z',
        },
        {
          'id': 'c-2',
          'code': 'JOVX-000124',
          'batchLabel': 'Batch 7',
          'status': 'IN_STOCK',
          'registeredAt': '2026-12-01T10:00:00Z',
        },
      ],
    });
    final stock = await repository.stock();
    expect(server.requests.single.line, 'GET /api/v1/admin/member-cards');
    expect(stock.counts, {
      CardStatus.inStock: 12,
      CardStatus.assigned: 3,
      CardStatus.suspended: 1,
    });
    expect(stock.cards, hasLength(2));
    final sold = stock.cards.first;
    expect(sold.id, 'c-1');
    expect(sold.code, 'JOVX-000123');
    expect(sold.batchLabel, 'Batch 7');
    expect(sold.status, CardStatus.assigned);
    expect(sold.memberId, 'm-1');
    expect(sold.registeredAt, DateTime.utc(2026, 12, 1, 10));
    expect(sold.assignedAt, DateTime.utc(2026, 12, 8, 10));
    expect(sold.suspendedAt, isNull);
    expect(stock.cards.last.status, CardStatus.inStock);
    expect(stock.cards.last.memberId, isNull);
  });

  test('stock sends the status and the trimmed search to the server', () async {
    await repository.stock(status: CardStatus.suspended, query: '  B7 ');
    expect(
      server.requests.single.line,
      'GET /api/v1/admin/member-cards?status=SUSPENDED&q=B7',
    );
    await repository.stock(status: CardStatus.inStock);
    expect(
      server.requests.last.line,
      'GET /api/v1/admin/member-cards?status=IN_STOCK',
    );
  });

  test('register posts one code under the batch, trimmed', () async {
    server.respond = (_) =>
        _json(200, {'added': 1, 'alreadyRegistered': [], 'invalid': []});
    final outcome = await repository.register(
      batchLabel: '  Batch 7 ',
      code: ' JOVX-000123 ',
    );
    expect(
      server.requests.single.line,
      'POST /api/v1/admin/member-cards/batches',
    );
    expect(server.requests.single.body, {
      'batchLabel': 'Batch 7',
      'codes': ['JOVX-000123'],
    });
    expect(outcome, CardRegistration.added);
  });

  test('register tells a known code and a refused code apart', () async {
    server.respond = (_) => _json(200, {
      'added': 0,
      'alreadyRegistered': ['JOVX-000123'],
      'invalid': [],
    });
    expect(
      await repository.register(batchLabel: 'B', code: 'JOVX-000123'),
      CardRegistration.alreadyRegistered,
    );
    server.respond = (_) => _json(200, {
      'added': 0,
      'alreadyRegistered': [],
      'invalid': ['??'],
    });
    expect(
      await repository.register(batchLabel: 'B', code: '??'),
      CardRegistration.invalid,
    );
  });

  test('the server codes and transport failures are told apart', () async {
    server.respond = (_) => _error(400, 'INVALID_REQUEST');
    expect(
      await failureOf(() => repository.register(batchLabel: 'B', code: 'C')),
      CardStockFailure.invalidRequest,
    );
    server.respond = (_) => _error(403, 'FORBIDDEN');
    expect(
      await failureOf(repository.stock),
      CardStockFailure.forbidden,
    );
    server.respond = (_) => _error(500, 'INTERNAL_ERROR');
    expect(await failureOf(repository.stock), CardStockFailure.unknown);
    server.respond = (_) => throw DioException(
      requestOptions: RequestOptions(path: '/'),
      type: DioExceptionType.connectionError,
    );
    expect(await failureOf(repository.stock), CardStockFailure.network);
  });
}
