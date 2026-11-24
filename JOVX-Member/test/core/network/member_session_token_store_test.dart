import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_flutter_clean/core/config/jovx_config.dart';
import 'package:jovx_flutter_clean/core/network/member_session_token_store.dart';
import 'package:jovx_flutter_clean/core/storage/member_session_identity.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';

class _Sessions extends SessionStore {
  StoredSession? stored;
  int clears = 0;

  @override
  Future<StoredSession?> readMember() async => stored;
  @override
  Future<void> writeMember(StoredSession session, {int? expectedGeneration}) async => stored = session;
  @override
  Future<void> clearMember() async {
    clears++;
    stored = null;
  }
}

String _part(Map<String, Object?> json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

/// An unsigned token: only the issuer matters here.
String _jwt(Object? issuer) => '${_part({'alg': 'none'})}.${_part({'iss': issuer, 'sub': 'u-1'})}.signature';

void main() {
  final supabaseIssuer = '${JovxConfig.supabaseUrl}/auth/v1';

  group('isSpringMemberToken', () {
    test('a token issued by the Supabase project is not a Spring token', () {
      expect(isSpringMemberToken(_jwt(supabaseIssuer)), isFalse);
      expect(isSpringMemberToken(_jwt(supabaseIssuer.toUpperCase())), isFalse);
      expect(isSpringMemberToken(_jwt('https://another-project.supabase.co/auth/v1')), isFalse);
      expect(isSpringMemberToken(_jwt('another-project.supabase.co/auth/v1')), isFalse);
      expect(
        isSpringMemberToken(_jwt('https://auth.jovx.example/auth/v1'), supabaseUrl: 'https://auth.jovx.example'),
        isFalse,
        reason: 'a custom Supabase domain is recognised by the configured host',
      );
    });

    test('every other token is treated as issued by the Spring API', () {
      expect(isSpringMemberToken(_jwt('https://api.jovx.example')), isTrue);
      expect(isSpringMemberToken(_jwt('jovx-api')), isTrue);
      expect(isSpringMemberToken(_jwt(null)), isTrue);
      expect(isSpringMemberToken('opaque-access-token'), isTrue);
      // The host decides, not a look-alike elsewhere in the issuer.
      expect(isSpringMemberToken(_jwt('https://api.jovx.example/supabase.co')), isTrue);
      expect(isSpringMemberToken(_jwt('https://notsupabase.co')), isTrue);
    });
  });

  group('MemberSessionTokenStore', () {
    late _Sessions sessions;
    late MemberSessionTokenStore store;

    setUp(() {
      sessions = _Sessions();
      store = MemberSessionTokenStore(sessions);
    });

    test('exposes a Spring session to the API client', () async {
      sessions.stored = StoredSession(accessToken: _jwt('jovx-api'), refreshToken: 'refresh-1');
      final tokens = await store.read();
      expect(tokens?.accessToken, sessions.stored!.accessToken);
      expect(tokens?.refreshToken, 'refresh-1');
    });

    test('hides a stored Supabase session without clearing it', () async {
      final legacy = StoredSession(accessToken: _jwt(supabaseIssuer), refreshToken: 'supabase-refresh');
      sessions.stored = legacy;

      expect(await store.read(), isNull);
      expect(await store.read(), isNull);
      expect(sessions.stored, same(legacy), reason: 'read() must not destroy the stored session');
      expect(sessions.clears, 0);
    });

    test('no session, or a half-stored one, is no token', () async {
      expect(await store.read(), isNull);
      sessions.stored = const StoredSession(accessToken: 'access', refreshToken: '');
      expect(await store.read(), isNull);
    });

    test('write and clear go to the member session', () async {
      await store.write(const AuthTokens(accessToken: 'a-2', refreshToken: 'r-2'));
      expect(sessions.stored?.refreshToken, 'r-2');
      await store.clear();
      expect(sessions.stored, isNull);
    });
  });
}
