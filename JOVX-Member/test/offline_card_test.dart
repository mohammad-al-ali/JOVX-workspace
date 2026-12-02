import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/card/data/card_repository.dart';
import 'package:jovx_flutter_clean/features/card/data/offline_card_service.dart';
import 'package:jovx_flutter_clean/features/card/data/offline_card_store.dart';
import 'package:jovx_flutter_clean/features/card/domain/offline_card.dart';

// The backend contract's test vector.
const _secret = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8';
const _device = '0011223344556677';
const _vectorCode = 'JX3.ABEiM0RVZncDi-Xg8BVl_iiJ0MSqr-DbdJrXxg';
final _vectorTime = DateTime.fromMillisecondsSinceEpoch(
  1785000000 * 1000,
  isUtc: true,
);

class _Clock extends DeviceClock {
  DateTime wall = _vectorTime;
  int? elapsed = 1000;
  int? boot = 7;
  void pass(Duration time) {
    wall = wall.add(time);
    if (elapsed != null) elapsed = elapsed! + time.inMilliseconds;
  }

  @override
  Future<ClockReading> read() async =>
      ClockReading(wall: wall, elapsedMs: elapsed, bootCount: boot);
}

class _Store extends OfflineCardStore {
  OfflineCardRecord? record;
  @override
  Future<OfflineCardRecord?> read() async => record;
  @override
  Future<void> write(OfflineCardRecord value) async => record = value;
  @override
  Future<void> clear() async => record = null;
  @override
  Future<String> installationId() async =>
      '3f2b6c1e-8d4a-4f0b-9c3e-1a2b3c4d5e6f';
}

class _Tokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async =>
      const spring.AuthTokens(accessToken: 'a', refreshToken: 'r');
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

/// Answers each call from [respond] and records what was asked.
class _Server implements HttpClientAdapter {
  _Server(this.respond);
  FutureOr<ResponseBody> Function(String call) respond;
  final calls = <String>[];
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    final call = '${options.method} ${options.path.split('/').last}';
    calls.add(call);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return respond(call);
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

ResponseBody _error(int status, String code) =>
    _json(status, {'code': code, 'status': status});

Map<String, Object> _times() => {
  'deviceId': _device,
  'stepSeconds': 30,
  'serverTime': _vectorTime.toIso8601String(),
  'expiresAt': _vectorTime.add(const Duration(days: 7)).toIso8601String(),
};

/// A server that accepts the enrolment and the contact.
ResponseBody _accepting(String call) => switch (call) {
  'PUT device' => _json(200, {..._times(), 'secret': _secret}),
  'POST contact' => _json(200, _times()),
  _ => _json(200, {
    'token': 'JX2.server',
    'expiresAt': DateTime.now()
        .add(const Duration(seconds: 60))
        .toUtc()
        .toIso8601String(),
  }),
};

OfflineCardRecord _record({ClockReading? at}) => OfflineCardRecord(
  owner: 'me',
  deviceId: _device,
  secret: _secret,
  stepSeconds: 30,
  serverTime: _vectorTime,
  expiresAt: _vectorTime.add(const Duration(days: 7)),
  answeredAt:
      at ?? ClockReading(wall: _vectorTime, elapsedMs: 1000, bootCount: 7),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('code', () {
    test('matches the contract test vector', () {
      final secret = base64Url.decode(base64Url.normalize(_secret));
      expect(offlineCardCode(secret, _device, 59500000), _vectorCode);
      expect(_vectorCode.length, 42);
    });

    test('changes at every step boundary and stops at the expiry', () {
      final record = _record();
      ClockReading after(Duration time) => ClockReading(
        wall: _vectorTime.add(time),
        elapsedMs: 1000 + time.inMilliseconds,
        bootCount: 7,
      );
      final first = record.codeAt(after(Duration.zero))!;
      expect(first.value, _vectorCode);
      expect(first.validFor, const Duration(seconds: 30));
      final late = record.codeAt(after(const Duration(seconds: 29)))!;
      expect(late.value, _vectorCode);
      expect(late.validFor, const Duration(seconds: 1));
      expect(
        record.codeAt(after(const Duration(seconds: 30)))!.value,
        isNot(_vectorCode),
      );
      expect(record.codeAt(after(const Duration(days: 7))), isNull);
    });

    test('changing the wall clock has no effect within one boot', () {
      final code = _record().codeAt(
        ClockReading(
          wall: _vectorTime.subtract(const Duration(days: 400)),
          elapsedMs: 6000,
          bootCount: 7,
        ),
      );
      expect(code!.value, _vectorCode);
      expect(code.validFor, const Duration(seconds: 25));
    });

    test('after a restart the wall clock counts, unless it went back', () {
      ClockReading rebooted(Duration passed) => ClockReading(
        wall: _vectorTime.add(passed),
        elapsedMs: 500,
        bootCount: 8,
      );
      expect(
        _record().codeAt(rebooted(const Duration(seconds: 10)))!.value,
        _vectorCode,
      );
      expect(_record().codeAt(rebooted(const Duration(days: -1))), isNull);
      expect(_record().codeAt(rebooted(const Duration(days: 8))), isNull);
    });

    test('a stored record reads back, a damaged one does not', () {
      final json = jsonDecode(jsonEncode(_record().toJson())) as Map;
      expect(OfflineCardRecord.fromJson(json)!.deviceId, _device);
      expect(OfflineCardRecord.fromJson({...json, 'secret': 'short'}), isNull);
      expect(OfflineCardRecord.fromJson({...json, 'deviceId': 'xyz'}), isNull);
      expect(OfflineCardRecord.fromJson('nonsense'), isNull);
    });

    test('the installation id is a stable random UUID', () async {
      FlutterSecureStorage.setMockInitialValues({});
      const store = OfflineCardStore();
      final id = await store.installationId();
      expect(
        id,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(await store.installationId(), id);
    });
  });

  group('enrolment', () {
    late _Server server;
    late _Store store;
    late _Clock clock;
    late String? owner;
    late spring.JovxApi api;
    late OfflineCardService service;

    setUp(() {
      server = _Server(_accepting);
      store = _Store();
      clock = _Clock();
      owner = 'me';
      final dio = spring.createJovxDio(
        baseUrl: 'http://test',
        tokens: _Tokens(),
      )..httpClientAdapter = server;
      api = spring.JovxApi(dio);
      service = OfflineCardService(
        store: store,
        clock: clock,
        owner: () async => owner,
        api: api,
      );
    });

    test('enrols, confirms and then works without a connection', () async {
      final outcome = await service.sync();
      expect(outcome.confirmed, isTrue);
      expect(server.calls, ['PUT device', 'POST contact']);
      server.offline = true;
      expect((await service.code())!.value, _vectorCode);
    });

    test('calls running together enrol once', () async {
      await Future.wait([service.sync(), service.sync(), service.sync()]);
      expect(server.calls.where((c) => c == 'PUT device'), hasLength(1));
    });

    test('a recent confirmation is reused unless forced', () async {
      await service.sync();
      server.calls.clear();
      await service.sync();
      expect(server.calls, isEmpty);
      await service.sync(force: true);
      expect(server.calls, ['POST contact']);
    });

    test('a replaced phone enrols again', () async {
      store.record = _record();
      var contacts = 0;
      server.respond = (call) =>
          call == 'POST contact' && contacts++ == 0
          ? _error(409, 'OFFLINE_DEVICE_NOT_ENROLLED')
          : _accepting(call);
      expect((await service.sync()).confirmed, isTrue);
      expect(server.calls, ['POST contact', 'PUT device', 'POST contact']);
    });

    test('an enrolment overtaken twice is dropped', () async {
      server.respond = (call) => call == 'POST contact'
          ? _error(409, 'OFFLINE_DEVICE_NOT_ENROLLED')
          : _accepting(call);
      expect((await service.sync()).confirmed, isFalse);
      expect(server.calls.where((c) => c == 'PUT device'), hasLength(2));
      expect(store.record, isNull);
    });

    for (final code in ['MEMBERSHIP_EXPIRED', 'CARD_NOT_ACTIVE']) {
      test('$code removes the enrolment and shows no code', () async {
        store.record = _record();
        server.respond = (_) => _error(409, code);
        expect((await service.sync()).refusal, code);
        expect(store.record, isNull);
        expect(await service.code(), isNull);
      });
    }

    test('a server without the feature leaves nothing behind', () async {
      server.respond = (_) => _error(503, 'OFFLINE_CODE_NOT_CONFIGURED');
      final outcome = await service.sync();
      expect([outcome.confirmed, outcome.refusal], [false, null]);
      expect(store.record, isNull);
    });

    test('no connection keeps the enrolment until it runs out', () async {
      store.record = _record();
      server.offline = true;
      await service.sync();
      expect(await service.code(), isNotNull);
      expect(await service.needsConnection(), isFalse);
      clock.pass(const Duration(days: 8));
      expect(await service.code(), isNull);
      expect(await service.needsConnection(), isTrue);
    });

    test('another account never reads the enrolment', () async {
      store.record = _record();
      owner = 'someone else';
      expect(await service.code(), isNull);
    });

    test('an answer arriving after sign-out is not kept', () async {
      final answer = Completer<ResponseBody>();
      server.respond = (_) => answer.future;
      final running = service.sync();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await service.wipe();
      owner = null;
      answer.complete(_accepting('PUT device'));
      await running;
      expect(store.record, isNull);
    });

    group('card repository', () {
      late CardRepository repository;

      setUp(() async {
        FlutterSecureStorage.setMockInitialValues({});
        final sessions = SessionStore();
        await sessions.writeMember(
          StoredSession(accessToken: 'a', refreshToken: 'r'),
        );
        repository = CardRepository(
          sessions: sessions,
          springApi: api,
          offlineCard: service,
        );
      });

      test('shows the phone code once enrolled', () async {
        final code = await repository.scanToken();
        expect([code.token, code.offline], [_vectorCode, true]);
        expect(server.calls, isNot(contains('POST scan-token')));
      });

      test('falls back to the server code without the feature', () async {
        server.respond = (call) => call == 'POST scan-token'
            ? _accepting(call)
            : _error(503, 'OFFLINE_CODE_NOT_CONFIGURED');
        final code = await repository.scanToken();
        expect([code.token, code.offline], ['JX2.server', false]);
      });

      test('asks for a connection when the codes ran out', () async {
        store.record = _record();
        clock.pass(const Duration(days: 8));
        server.offline = true;
        await expectLater(
          repository.scanToken(),
          throwsA(
            isA<JovxApiException>().having(
              (e) => e.code,
              'code',
              'OFFLINE_CODE_EXPIRED',
            ),
          ),
        );
      });
    });
  });
}
