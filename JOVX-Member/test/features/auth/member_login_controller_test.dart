import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_locale.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  bool failClear = false;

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
    if (failClear) throw StateError('secure storage unavailable');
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
  int calls = 0;

  /// What the server answer does to the device, e.g. a rejected session.
  void Function()? onMe;

  @override
  Future<MemberSnapshot> me() async {
    calls++;
    onMe?.call();
    throw StateError('offline');
  }
}

class _Controller extends JovxController {
  _Controller(_Sessions sessions, _Auth auth, _Members members)
      : super(
          sessions: sessions,
          cache: _Cache(),
          memberRepo: members,
          homeBootstrapRepo: _Home(),
          memberAuth: auth,
        );
  // boot() schedules a catalog refresh; these tests are about the session.
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;
}

void main() {
  late _Sessions sessions;
  late _Auth auth;
  late _Members members;
  late JovxController controller;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    sessions = _Sessions();
    auth = _Auth(sessions);
    members = _Members();
    controller = _Controller(sessions, auth, members);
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

  test('failure messages come from the localization layer in the app language', () async {
    await controller.setAppLanguage(JovxAppLanguage.en);
    auth.next = const LoginFailure(LoginFailureReason.locked, retryAfter: Duration(seconds: 61));
    await controller.login('JVX-000042', '000000');
    expect(controller.error, const JovxEntryStrings(JovxAppLanguage.en).loginLocked(2));

    await controller.setAppLanguage(JovxAppLanguage.ar);
    auth.next = const LoginFailure(LoginFailureReason.invalidCredentials);
    await controller.login('JVX-000042', '000000');
    expect(controller.error, 'رقم العضوية أو الهاتف أو PIN غير صحيح.');
  });

  test('logout ends the server session before the tokens are deleted', () async {
    await controller.login('JVX-000042', '048291');
    await controller.logout();
    expect(sessions.log, ['revoke:refresh', 'clear']);
    expect(controller.loggedIn, isFalse);
  });

  test('logout signs out in memory even when clearing local storage fails', () async {
    await controller.login('JVX-000042', '048291');
    var gate = 0;
    controller.appGateNotifier.addListener(() => gate++);
    sessions.failClear = true;

    await expectLater(controller.logout(), throwsStateError);
    expect(controller.loggedIn, isFalse);
    expect(controller.member, isNull);
    expect(gate, 1, reason: 'the app returns to sign-in');

    // The sign-out guard was released: the next sign-in and sign-out work.
    sessions.failClear = false;
    expect(await controller.login('JVX-000042', '048291'), isTrue);
    await controller.logout();
    expect(controller.loggedIn, isFalse);
  });

  group('boot', () {
    String part(Map<String, Object?> json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
    String jwt(String issuer) => '${part({'alg': 'none'})}.${part({'iss': issuer, 'sub': 'u-1'})}.s';

    test('a stored session the server rejects during validation means signed out', () async {
      sessions.stored = const StoredSession(accessToken: 'access', refreshToken: 'refresh');
      // The API client clears the store when the refresh is refused, then the call fails.
      members.onMe = () => sessions.stored = null;

      await controller.boot();

      expect(members.calls, 1);
      expect(controller.loggedIn, isFalse);
      expect(controller.member, isNull);
      expect(controller.initializing, isFalse);
    });

    test('a validation that merely fails offline keeps the member signed in', () async {
      sessions.stored = const StoredSession(accessToken: 'access', refreshToken: 'refresh');

      await controller.boot();

      expect(members.calls, 1);
      expect(controller.loggedIn, isTrue);
      expect(sessions.log, isEmpty);
      await controller.logout(); // stops the scheduled member refresh
    });

    test('a stored Supabase session is dropped locally and never validated against the API', () async {
      sessions.stored = StoredSession(
        accessToken: jwt('https://mxtyrcxofcswcrfcjvaf.supabase.co/auth/v1'),
        refreshToken: 'supabase-refresh',
      );

      await controller.boot();

      expect(controller.loggedIn, isFalse);
      expect(sessions.stored, isNull);
      expect(sessions.log, ['clear'], reason: 'cleared once, with no server call');
      expect(members.calls, 0);
      expect(controller.error, isEmpty);
    });

    test('a stored Spring session survives boot', () async {
      SharedPreferences.setMockInitialValues({'jovx_member_role_isolation_v1': true});
      sessions.stored = StoredSession(accessToken: jwt('https://api.jovx.example'), refreshToken: 'refresh');

      await controller.boot();

      expect(controller.loggedIn, isTrue);
      expect(members.calls, 0);
      expect(sessions.log, isEmpty);
      await controller.logout();
    });
  });
}
