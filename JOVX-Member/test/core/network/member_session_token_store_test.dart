import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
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

/// The shape the Spring API issues: `r1.` + 32 bytes in unpadded base64url (43 characters).
final _springRefresh = 'r1.${base64Url.encode(List<int>.generate(32, (i) => 255 - i * 7)).replaceAll('=', '')}';

/// A Supabase access token (a JWT) and the refresh tokens Supabase has used.
final _supabaseJwt = '${_part({'alg': 'HS256'})}.${_part({'iss': 'https://p.supabase.co/auth/v1', 'sub': 'u'})}.sig';

StoredSession _session(String refresh, {String access = 'access'}) =>
    StoredSession(accessToken: access, refreshToken: refresh);

void main() {
  group('isSpringMemberSession', () {
    test('accepts a session whose refresh token has the Spring shape', () {
      expect(_springRefresh.length, 46);
      expect(isSpringMemberSession(_session(_springRefresh)), isTrue);
      expect(isSpringMemberSession(_session('r1.${'A' * 43}')), isTrue);
      expect(isSpringMemberSession(_session('r1.${'-_' * 21}z')), isTrue);
    });

    test('refuses a Supabase session, whatever its refresh token looks like', () {
      for (final refresh in [
        _supabaseJwt, // a JWT
        'v2bqkz5xw3hn', // the short opaque token
        'AbCdEfGhIjKlMnOpQrStUv', // the older 22 character token
        'supabase-refresh',
      ]) {
        expect(isSpringMemberSession(_session(refresh, access: _supabaseJwt)), isFalse, reason: refresh);
      }
    });

    test('refuses anything that only resembles the Spring shape', () {
      for (final refresh in [
        '',
        'r1.',
        'r1.${'A' * 42}',
        'r1.${'A' * 44}',
        'r2.${'A' * 43}',
        'R1.${'A' * 43}',
        'r1x${'A' * 43}',
        'r1.${'A' * 42}=',
        'r1.${'A' * 42}+',
        ' r1.${'A' * 43}',
        'r1.${'A' * 43}\n',
        'x r1.${'A' * 43}',
      ]) {
        expect(isSpringMemberSession(_session(refresh)), isFalse, reason: '"$refresh"');
      }
    });

    test('refuses a session without an access token', () {
      expect(isSpringMemberSession(_session(_springRefresh, access: '')), isFalse);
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
      sessions.stored = _session(_springRefresh, access: 'spring-access');
      final tokens = await store.read();
      expect(tokens?.accessToken, 'spring-access');
      expect(tokens?.refreshToken, _springRefresh);
    });

    test('hides a stored Supabase session without clearing it', () async {
      final legacy = _session('supabase-refresh', access: _supabaseJwt);
      sessions.stored = legacy;

      expect(await store.read(), isNull);
      expect(await store.read(), isNull);
      expect(sessions.stored, same(legacy), reason: 'read() must not destroy the stored session');
      expect(sessions.clears, 0);
    });

    test('no session, or a half-stored one, is no token', () async {
      expect(await store.read(), isNull);
      sessions.stored = _session('');
      expect(await store.read(), isNull);
      sessions.stored = _session(_springRefresh, access: '');
      expect(await store.read(), isNull);
    });

    test('write and clear go to the member session', () async {
      await store.write(AuthTokens(accessToken: 'a-2', refreshToken: _springRefresh));
      expect(sessions.stored?.refreshToken, _springRefresh);
      await store.clear();
      expect(sessions.stored, isNull);
    });
  });
}
