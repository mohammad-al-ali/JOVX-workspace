import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/storage/admin_session_store.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AdminSessionStore store;
  const old = AdminSession(accessToken: 'old', refreshToken: 'old-refresh', expiresAt: 1, tokenType: 'bearer');
  const fresh = AdminSession(accessToken: 'fresh', refreshToken: 'fresh-refresh', expiresAt: 4102444800, tokenType: 'bearer');
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    store = AdminSessionStore();
    await store.clear();
  });
  test('late refresh cannot resurrect a logged out session', () async {
    await store.write(old);
    final started = Completer<void>();
    final response = Completer<http.Response>();
    final api = AdminApi(sessions: store, client: MockClient((_) {
      started.complete();
      return response.future;
    }));
    final request = api.refresh(old);
    final assertion = expectLater(request, throwsA(isA<AdminApiException>().having((e) => e.code, 'code', 'SESSION_CHANGED')));
    await started.future;
    await store.clear();
    response.complete(http.Response(jsonEncode(fresh.toJson()), 200));
    await assertion;
    expect(await store.read(), isNull);
    expect(await store.storage.read(key: 'jovx.admin.session.v1'), isNull);
  });
  test('temporary bootstrap failure retains the stored session', () async {
    await store.write(fresh);
    final repo = AdminRepository(api: AdminApi(sessions: store, client: MockClient((_) async => http.Response('{"error":"SERVER_UNAVAILABLE"}', 503))));
    await expectLater(repo.bootstrap(), throwsA(isA<AdminApiException>()));
    expect(await store.read(), same(fresh));
  });
  test('definitive refresh rejection clears the invalid session', () async {
    await store.write(old);
    final api = AdminApi(sessions: store, client: MockClient((_) async => http.Response('{"error_code":"refresh_token_not_found"}', 400)));
    await expectLater(api.refresh(old), throwsA(isA<AdminApiException>()));
    expect(await store.read(), isNull);
  });
  test('queued persistence ends with logout deletion', () async {
    final writing = store.write(fresh);
    final clearing = store.clear();
    await Future.wait([writing, clearing]);
    expect(store.current, isNull);
    expect(await store.storage.read(key: 'jovx.admin.session.v1'), isNull);
  });
  test('stale response cannot clear a newer login', () async {
    await store.write(old);
    await store.write(fresh);
    await store.clearIfCurrent(old);
    expect(await store.read(), same(fresh));
  });
}
