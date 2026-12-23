import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/storage/member_session_identity.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';

String _token(String user, {int version = 1}) {
  String part(Map<String, Object> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({
    'iss': 'https://test.example/auth/v1',
    'sub': user,
    'version': version,
  })}.signature';
}

StoredSession _session(String user, {int version = 1}) => StoredSession(
      accessToken: _token(user, version: version),
      refreshToken: 'test-refresh-$user-$version',
      expiresAt: 2000000000,
    );

void main() {
  final manager = SessionManager.instance;
  setUp(manager.clearMember);
  tearDown(manager.clearMember);

  test('cache identity is not a credential or authorization decision', () {
    expect(memberCacheIdentity('malformed'), isNull);
    expect(memberCacheIdentity(_token('member-a')),
        memberCacheIdentity(_token('member-a', version: 2)));
    expect(memberCacheIdentity(_token('member-a')),
        isNot(memberCacheIdentity(_token('member-b'))));
  });

  test('identity epoch changes on account switch but not token refresh', () {
    manager.setMember(_session('member-a'));
    final epoch = manager.memberIdentityEpoch;
    final generation = manager.memberGeneration;
    manager.setMember(_session('member-a', version: 2));
    expect(manager.memberIdentityEpoch, epoch);
    expect(manager.memberGeneration, generation);
    manager.setMember(_session('member-b'));
    expect(manager.memberIdentityEpoch, epoch + 1);
    expect(manager.memberGeneration, generation);
  });
}
