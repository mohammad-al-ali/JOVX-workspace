import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/members/data/api_member_directory_repository.dart';
import 'package:jovx_admin_flutter/features/members/domain/member_directory.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Server implements HttpClientAdapter {
  ResponseBody Function(RequestOptions request) respond = (_) => _json(200, []);
  final requests = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    final query = options.uri.query;
    requests.add(
      '${options.method} ${options.uri.path}${query.isEmpty ? '' : '?$query'}',
    );
    return respond(options);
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

const _memberId = '0d9d1b06-6a0f-4a5e-8f0b-2f7c1c1f8a11';

void main() {
  late _Server server;
  late ApiMemberDirectoryRepository repository;

  setUp(() {
    server = _Server();
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())
      ..httpClientAdapter = server;
    repository = ApiMemberDirectoryRepository(JovxApi(dio));
  });

  Future<MemberDirectoryFailure> failureOf(
    Future<Object?> Function() call,
  ) async {
    try {
      await call();
    } on MemberDirectoryException catch (error) {
      return error.reason;
    }
    fail('expected a MemberDirectoryException');
  }

  test('search sends the trimmed text and reads the rows', () async {
    server.respond = (_) => _json(200, [
      {
        'id': _memberId,
        'memberNumber': 'JX-000042',
        'name': ' Ahmad ',
        'phone': '+963944123456',
        'planName': 'Platinum',
        'expiresAt': '2027-12-08T10:00:00Z',
        'state': 'ACTIVE',
        'claimed': true,
        'cardStatus': 'SUSPENDED',
      },
      {
        'id': 'm-2',
        'memberNumber': 'JX-000043',
        'name': '',
        'phone': '',
        'planName': '',
        'expiresAt': '2026-01-01T00:00:00Z',
        'state': 'EXPIRED',
        'claimed': false,
      },
    ]);
    final rows = await repository.search('  ahmad ');
    expect(server.requests.single, 'GET /api/v1/admin/members?q=ahmad');
    expect(rows, hasLength(2));
    expect(rows.first.id, _memberId);
    expect(rows.first.memberNumber, 'JX-000042');
    expect(rows.first.name, 'Ahmad');
    expect(rows.first.phone, '+963944123456');
    expect(rows.first.planName, 'Platinum');
    expect(rows.first.expiresAt, DateTime.utc(2027, 12, 8, 10));
    expect(rows.first.state, MembershipState.active);
    expect(rows.first.claimed, isTrue);
    expect(rows.first.cardStatus, MemberCardStatus.suspended);
    expect(rows.last.state, MembershipState.expired);
    expect(rows.last.claimed, isFalse);
    // No card is linked: the server leaves the status out.
    expect(rows.last.cardStatus, isNull);
  });

  test('a blank search asks for the recent members without q', () async {
    await repository.search('   ');
    expect(server.requests.single, 'GET /api/v1/admin/members');
  });

  test('a filter is sent for the server to apply', () async {
    await repository.search('', filter: MemberFilter.cardSuspended);
    expect(
      server.requests.single,
      'GET /api/v1/admin/members?filter=CARD_SUSPENDED',
    );
  });

  test('a state the app does not know is kept as unknown', () async {
    server.respond = (_) => _json(200, [
      {'id': 'm-1', 'state': 'FROZEN', 'cardStatus': 'LOST'},
    ]);
    final row = (await repository.search('')).single;
    expect(row.state, MembershipState.unknown);
    expect(row.cardStatus, MemberCardStatus.unknown);
  });

  test('file reads the member and the linked card', () async {
    server.respond = (_) => _json(200, {
      'id': _memberId,
      'memberNumber': 'JX-000042',
      'name': 'Ahmad',
      'phone': '+963944123456',
      'planId': 'p-1',
      'planName': 'Platinum',
      'startsAt': '2026-12-08T10:00:00Z',
      'expiresAt': '2027-12-08T10:00:00Z',
      'state': 'ACTIVE',
      'claimed': false,
      'card': {
        'id': 'c-1',
        'code': 'JOVX-000123',
        'batchLabel': ' Batch 7 ',
        'status': 'ASSIGNED',
        'memberId': _memberId,
        'registeredAt': '2026-12-01T10:00:00Z',
        'assignedAt': '2026-12-08T10:00:00Z',
      },
      'payments': [],
    });
    final file = await repository.file(_memberId);
    expect(server.requests.single, 'GET /api/v1/admin/members/$_memberId');
    expect(file.memberNumber, 'JX-000042');
    expect(file.planName, 'Platinum');
    expect(file.startsAt, DateTime.utc(2026, 12, 8, 10));
    expect(file.expiresAt, DateTime.utc(2027, 12, 8, 10));
    expect(file.state, MembershipState.active);
    expect(file.claimed, isFalse);
    expect(file.card!.code, 'JOVX-000123');
    expect(file.card!.batchLabel, 'Batch 7');
    expect(file.card!.status, MemberCardStatus.assigned);
    expect(file.card!.assignedAt, DateTime.utc(2026, 12, 8, 10));
    expect(file.card!.suspendedAt, isNull);
  });

  test('file without a card has none', () async {
    server.respond = (_) => _json(200, {'id': _memberId, 'state': 'EXPIRED'});
    final file = await repository.file(_memberId);
    expect(file.card, isNull);
    expect(file.state, MembershipState.expired);
  });

  test('family reads the slots and the accounts', () async {
    server.respond = (_) => _json(200, {
      'slots': 3,
      'used': 1,
      'accounts': [
        {
          'id': 'f-1',
          'name': ' Sara ',
          'phone': '+963944000111',
          'createdAt': '2026-12-10T09:00:00Z',
          'pointsEarned': 40,
        },
      ],
    });
    final family = await repository.family(_memberId);
    expect(
      server.requests.single,
      'GET /api/v1/admin/members/$_memberId/family-accounts',
    );
    expect(family.slots, 3);
    expect(family.used, 1);
    expect(family.accounts.single.name, 'Sara');
    expect(family.accounts.single.phone, '+963944000111');
    expect(family.accounts.single.createdAt, DateTime.utc(2026, 12, 10, 9));
  });

  test('suspendCard posts the suspension', () async {
    server.respond = (_) => ResponseBody.fromString('', 204);
    await repository.suspendCard(_memberId);
    expect(
      server.requests.single,
      'POST /api/v1/admin/members/$_memberId/card/suspension',
    );
  });

  test('the edit, reactivation and deletion go to their routes; refusals are told apart', () async {
    server.respond = (_) => ResponseBody.fromString('', 204);
    await repository.updateIdentity(_memberId, name: ' Sara ', phone: '0939000009');
    await repository.reactivateCard(_memberId);
    await repository.replaceCard(_memberId, cardCode: 'JOVX-CARD-0002');
    expect(server.requests, [
      'PUT /api/v1/admin/members/$_memberId/identity',
      'POST /api/v1/admin/members/$_memberId/card/reactivation',
      'PUT /api/v1/admin/members/$_memberId/card',
    ]);
    for (final (code, status, reason) in [
      ('PHONE_ALREADY_REGISTERED', 409, MemberDirectoryFailure.phoneTaken),
      ('INVALID_REQUEST', 400, MemberDirectoryFailure.invalidDetails),
      ('CARD_NOT_AVAILABLE', 409, MemberDirectoryFailure.cardNotAvailable),
      ('INVALID_CARD_CODE', 400, MemberDirectoryFailure.invalidCardCode),
      ('INVALID_RECOVERY_CODE', 400, MemberDirectoryFailure.invalidRecoveryCode),
      ('CARD_NOT_SUSPENDED', 409, MemberDirectoryFailure.cardNotSuspended),
    ]) {
      server.respond = (_) => _error(status, code);
      expect(await failureOf(() => repository.reactivateCard(_memberId)), reason);
    }
  });

  test('resetPin puts the new PIN; a refusal is told apart', () async {
    server.respond = (_) => ResponseBody.fromString('', 204);
    await repository.resetPin(_memberId, '482915');
    expect(server.requests.single, 'PUT /api/v1/admin/members/$_memberId/pin');

    for (final (code, status, reason) in [
      ('PIN_TOO_WEAK', 400, MemberDirectoryFailure.pinTooWeak),
      ('MEMBER_NOT_CLAIMED', 409, MemberDirectoryFailure.memberNotClaimed),
    ]) {
      server.respond = (_) => _error(status, code);
      expect(await failureOf(() => repository.resetPin(_memberId, '482915')), reason);
    }
  });

  test('the server codes and transport failures are told apart', () async {
    server.respond = (_) => _error(404, 'MEMBER_NOT_FOUND');
    expect(
      await failureOf(() => repository.file(_memberId)),
      MemberDirectoryFailure.memberNotFound,
    );
    server.respond = (_) => _error(409, 'CARD_NOT_ACTIVE');
    expect(
      await failureOf(() => repository.suspendCard(_memberId)),
      MemberDirectoryFailure.cardNotActive,
    );
    server.respond = (_) => _error(403, 'FORBIDDEN');
    expect(
      await failureOf(() => repository.search('')),
      MemberDirectoryFailure.forbidden,
    );
    server.respond = (_) => _error(500, 'INTERNAL_ERROR');
    expect(
      await failureOf(() => repository.family(_memberId)),
      MemberDirectoryFailure.unknown,
    );
    server.respond = (_) => throw DioException.connectionError(
      requestOptions: RequestOptions(),
      reason: 'offline',
    );
    expect(
      await failureOf(() => repository.search('')),
      MemberDirectoryFailure.network,
    );
  });
}
