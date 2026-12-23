import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_flutter_clean/core/network/partner_session_token_store.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';

import '../../features/partner_mode/_partner_test_support.dart';

void main() {
  late PartnerSessions sessions;
  late PartnerSessionTokenStore tokens;

  setUp(() {
    sessions = PartnerSessions();
    tokens = PartnerSessionTokenStore(sessions);
  });

  test('a Spring partner session is the API client\'s session', () async {
    sessions.stored = StoredSession(accessToken: 'a', refreshToken: springRefresh('x'));
    final read = await tokens.read();
    expect(read?.accessToken, 'a');
    expect(read?.refreshToken, springRefresh('x'));
  });

  test('a session from the old server does not exist for the API client, and is not cleared by it', () async {
    sessions.stored = const StoredSession(accessToken: 'supabase-jwt', refreshToken: 'opaque');
    expect(await tokens.read(), isNull);
    expect(sessions.stored, isNotNull);
  });

  test('a refreshed pair replaces the partner session, and clear empties only that slot', () async {
    await tokens.write(AuthTokens(accessToken: 'b', refreshToken: springRefresh('y')));
    expect(sessions.stored?.accessToken, 'b');
    await tokens.clear();
    expect(sessions.stored, isNull);
  });
}
