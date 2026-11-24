import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/storage/app_cache.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/auth/domain/member_auth_repository.dart';
import 'package:jovx_flutter_clean/features/home/data/home_bootstrap_repository.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

class _Sessions extends SessionStore {
  StoredSession? stored;
  int generation = 0;
  final log = <String>[];

  @override
  StoredSession? get currentMember => stored;
  @override
  int get memberGeneration => generation;
  @override
  String? get memberIdentity => stored?.accessToken;
  @override
  Future<StoredSession?> readMember() async => stored;
  @override
  Future<void> clearPartner() async {}
  @override
  Future<void> clearMember() async {
    log.add('clear');
    stored = null;
    generation++;
  }
}

class _Auth implements MemberAuthRepository {
  _Auth(this.sessions);
  final _Sessions sessions;
  LoginFailure? next;

  @override
  Future<void> login({required String identifier, required String pin}) async {
    if (next != null) throw next!;
    sessions.stored = const StoredSession(accessToken: 'access', refreshToken: 'refresh');
  }

  @override
  Future<void> logout() async => sessions.log.add('revoke:${sessions.stored?.refreshToken}');
}

class _Cache extends AppCache {
  @override
  Future<void> saveMember(MemberSnapshot member) async {}
  @override
  Future<void> clearMember() async {}
}

class _Home extends HomeBootstrapRepository {
  @override
  Future<HomeBootstrapSnapshot> load() async => throw StateError('not migrated');
}

class _Members extends MemberRepository {
  @override
  Future<MemberSnapshot> me() async => throw StateError('offline');
}

class _Controller extends JovxController {
  _Controller(_Sessions sessions, _Auth auth)
      : super(
          sessions: sessions,
          cache: _Cache(),
          memberRepo: _Members(),
          homeBootstrapRepo: _Home(),
          memberAuth: auth,
        );
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;
}

void main() {
  late _Sessions sessions;
  late _Auth auth;
  late JovxController controller;

  setUp(() {
    sessions = _Sessions();
    auth = _Auth(sessions);
    controller = _Controller(sessions, auth);
  });
  tearDown(() => controller.dispose());

  test('a successful sign-in opens the member area', () async {
    expect(await controller.login('JVX-000042', '048291'), isTrue);
    expect(controller.loggedIn, isTrue);
    expect(controller.error, isEmpty);
    expect(controller.busy, isFalse);
  });

  test('each failure reason has its own message and keeps the user signed out', () async {
    final messages = <String>{};
    for (final reason in LoginFailureReason.values) {
      auth.next = LoginFailure(reason, retryAfter: const Duration(seconds: 61));
      expect(await controller.login('JVX-000042', '000000'), isFalse);
      expect(controller.loggedIn, isFalse);
      expect(controller.error, isNotEmpty);
      messages.add(controller.error);
    }
    // sessionChanged and unknown share the generic message.
    expect(messages.length, LoginFailureReason.values.length - 1);

    auth.next = const LoginFailure(LoginFailureReason.locked, retryAfter: Duration(seconds: 61));
    await controller.login('JVX-000042', '000000');
    expect(controller.error, contains('2'), reason: 'the wait is rounded up to whole minutes');
  });

  test('logout ends the server session before the tokens are deleted', () async {
    await controller.login('JVX-000042', '048291');
    await controller.logout();
    expect(sessions.log, ['revoke:refresh', 'clear']);
    expect(controller.loggedIn, isFalse);
  });
}
