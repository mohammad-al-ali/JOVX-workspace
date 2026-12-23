import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';

import '_partner_test_support.dart';

void main() {
  late PartnerSessions sessions;
  late int requests;

  setUp(() {
    requests = 0;
    sessions = PartnerSessions()..stored = StoredSession(accessToken: 'spring-access', refreshToken: springRefresh('mine'));
  });

  Future<String> code(Future<Object?> Function() call) async {
    try {
      await call();
    } on JovxApiException catch (e) {
      return e.code;
    }
    fail('expected a failure');
  }

  test('a Spring partner session is never sent to Supabase and a legacy call never signs it out', () async {
    final session = sessions.stored!;
    final api = JovxApi(client: MockClient((_) async { requests++; return http.Response('{}', 401); }), sessions: sessions);
    expect(await code(() => api.function('partner-store', session: session, sessionRole: JovxSessionRole.partner)), 'FEATURE_NOT_MIGRATED');
    expect(await code(() => api.rpc('any_rpc', session: session, sessionRole: JovxSessionRole.partner)), 'FEATURE_NOT_MIGRATED');
    expect(await code(() => api.refresh(session, role: JovxSessionRole.partner)), 'FEATURE_NOT_MIGRATED');
    expect(requests, 0);
    expect(sessions.stored, isNotNull);
    expect(sessions.clears, 0);
  });

  test('a legacy partner session still reaches the legacy functions', () async {
    final api = JovxApi(client: MockClient((_) async { requests++; return http.Response('{"ok":true}', 200); }), sessions: sessions);
    const old = StoredSession(accessToken: 'supabase-jwt', refreshToken: 'opaque');
    await api.function('partner-store', session: old, sessionRole: JovxSessionRole.partner);
    expect(requests, 1);
  });
}
