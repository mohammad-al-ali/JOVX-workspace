import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/auth/domain/member_auth_repository.dart';
import 'package:jovx_flutter_clean/features/card/data/card_repository.dart';

class _Sessions extends SessionStore {
  StoredSession? stored;
  @override
  StoredSession? get currentMember => stored;
}

class _Auth implements MemberAuthRepository {
  _Auth(this.onLogin);
  final void Function() onLogin;
  @override
  Future<void> login({required String identifier, required String pin}) async => onLogin();
  @override
  Future<void> familyLogin({required String phone, required String pin}) => throw UnimplementedError();
  @override
  Future<void> logout() async {}
}

void main() {
  late _Sessions sessions;

  Future<Object> failureOf(void Function() onLogin) async {
    final repository = CardRepository(sessions: sessions, memberAuth: _Auth(onLogin));
    try {
      await repository.loginExisting(memberNumber: 'JVX-000042', pin: '048291');
    } catch (error) {
      return error;
    }
    fail('expected a failure');
  }

  setUp(() => sessions = _Sessions());

  test('returns the session the sign-in stored', () async {
    final repository = CardRepository(
      sessions: sessions,
      memberAuth: _Auth(() => sessions.stored = StoredSession(accessToken: 'a', refreshToken: 'r1.${'A' * 43}')),
    );
    final session = await repository.loginExisting(memberNumber: 'JVX-000042', pin: '048291');
    expect(session.accessToken, 'a');
  });

  test('a LoginFailure keeps its specific code and wait', () async {
    final error = await failureOf(
      () => throw const LoginFailure(LoginFailureReason.locked, retryAfter: Duration(seconds: 61)),
    );
    expect(error, isA<JovxApiException>());
    expect((error as JovxApiException).code, 'account_locked');
    expect(error.data['retry_after_minutes'], 2);
  });

  test('any other error reaches the screen as the generic JovxApiException', () async {
    for (final thrown in <Object>[StateError('secure storage'), ArgumentError('x'), Exception('boom')]) {
      final error = await failureOf(() => throw thrown);
      expect(error, isA<JovxApiException>(), reason: '$thrown');
      expect((error as JovxApiException).code, 'LOGIN_FAILED');
    }
  });

  test('a JovxApiException passes through unchanged', () async {
    final error = await failureOf(() => throw JovxApiException('SESSION_CHANGED'));
    expect((error as JovxApiException).code, 'SESSION_CHANGED');
  });
}
