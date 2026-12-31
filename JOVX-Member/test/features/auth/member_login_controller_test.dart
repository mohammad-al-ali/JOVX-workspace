import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/member_location/domain/member_place.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_locale.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/storage/app_cache.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/auth/domain/member_auth_repository.dart';
import 'package:jovx_flutter_clean/features/home/data/home_bootstrap_repository.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_favourites_repository.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

/// A refresh token in the shape the Spring API issues.
final _springRefresh = 'r1.${'A' * 43}';
final _springSession = StoredSession(accessToken: 'access', refreshToken: _springRefresh);
const _supabaseSession = StoredSession(accessToken: 'supabase-access', refreshToken: 'supabase-refresh');

/// A family account's session: the Spring access token names the FAMILY_MEMBER role.
final _familySession = StoredSession(
  accessToken: 'h.${base64Url.encode(utf8.encode(jsonEncode({'iss': 'jovx', 'sub': 'f-1', 'role': 'FAMILY_MEMBER'}))).replaceAll('=', '')}.s',
  refreshToken: _springRefresh,
);

MemberSnapshot _familySnapshot() => const MemberSnapshot(
      name: 'ابن العضو',
      phone: '+963911111111',
      memberNumber: 'JVX-000042',
      status: 'active',
      planNameAr: 'ذهبية',
      expiresAt: null,
      familySlots: 0,
      daysRemaining: 30,
      savings: 0,
      points: 0,
      avatarUrl: '',
      membershipKind: 'family',
      primaryMembershipId: '',
      recentTransactions: [],
    );

class _Sessions extends SessionStore {
  StoredSession? stored;
  int generation = 0;
  final log = <String>[];

  /// How many of the next member-session deletes fail.
  int failClears = 0;

  @override
  StoredSession? get currentMember => stored;
  @override
  int get memberGeneration => generation;
  @override
  String? get memberIdentity => stored?.accessToken;
  @override
  Future<StoredSession?> readMember() async => stored;
  @override
  Future<void> writeMember(StoredSession session, {int? expectedGeneration}) async {
    log.add('write');
    stored = session;
  }
  @override
  Future<StoredSession?> readPartner() async => null;
  @override
  Future<void> clearPartner() async {}
  @override
  Future<void> clearMember() async {
    log.add('clear');
    if (failClears > 0) {
      failClears--;
      throw StateError('secure storage unavailable');
    }
    stored = null;
    generation++;
  }
}

class _Auth implements MemberAuthRepository {
  _Auth(this.sessions);
  final _Sessions sessions;
  LoginFailure? next;

  /// What the server says the next phone sign-in is for.
  SignedInAccount account = SignedInAccount.member;

  /// The server's answer to the shared sign-in is a family account's session.
  bool familyOnLogin = false;

  @override
  Future<SignedInAccount> login({required String identifier, required String pin}) async {
    if (next != null) throw next!;
    if (account == SignedInAccount.member) sessions.stored = familyOnLogin ? _familySession : _springSession;
    return account;
  }

  @override
  Future<SignedInAccount> cardLogin({required String cardCode, required String pin}) =>
      login(identifier: cardCode, pin: pin);

  @override
  Future<void> familyLogin({required String phone, required String pin}) async {
    familyCalls.add(phone);
    if (next != null) throw next!;
    sessions.stored = _familySession;
  }

  final familyCalls = <String>[];

  @override
  Future<void> logout() async => sessions.log.add('revoke');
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

  /// The answer of me(); null means offline.
  MemberSnapshot? answer;

  @override
  Future<MemberSnapshot> me() async {
    calls++;
    onMe?.call();
    return answer ?? (throw StateError('offline'));
  }
}

class _Places implements MemberPlaceStore {
  int cleared = 0;

  @override
  Future<MemberPlace?> read() async => null;
  @override
  Future<void> write(MemberPlace place) async {}
  @override
  Future<void> clear() async => cleared++;
}

/// The favourite partners the server keeps for each signed-in account.
class _Hearts implements PartnerFavouritesRepository {
  _Hearts(this.sessions);
  final _Sessions sessions;
  final byAccount = <String?, Set<String>>{};
  int reads = 0;

  @override
  Future<Set<String>> ids() async {
    reads++;
    return {...?byAccount[sessions.stored?.accessToken]};
  }

  @override
  Future<void> set(String partnerId, {required bool favourite}) async {}
}

class _Controller extends JovxController {
  _Controller(_Sessions sessions, _Auth auth, _Members members,
      [MemberPlaceStore? places, PartnerFavouritesRepository? hearts, Future<void> Function()? onPartner])
      : super(
          onPartnerSignedIn: onPartner,
          partnerFavouritesRepo: hearts ?? _Hearts(sessions),
          memberPlaces: places ?? _Places(),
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

  group('the saved position kept on the phone', () {
    late _Places places;
    late JovxController signedIn;

    setUp(() async {
      places = _Places();
      signedIn = _Controller(sessions, auth, members, places);
      await signedIn.login('JVX-000042', '048291');
    });
    tearDown(() => signedIn.dispose());

    test('is cleared at sign-out', () async {
      await signedIn.logout();

      expect(places.cleared, 1);
    });

    test('is cleared when the server ends the session', () async {
      sessions.stored = null;
      // What the session store does when a refresh is refused.
      SessionManager.instance.clearMember();
      await Future<void>.delayed(Duration.zero);

      expect(signedIn.loggedIn, isFalse);
      expect(places.cleared, 1);
    });
  });

  test('a partner signing in with the same phone and PIN opens the partner area, not the member one', () async {
    auth.account = SignedInAccount.partner;

    expect(await controller.login('0911111111', '048291'), isTrue);

    expect(controller.partnerLoggedIn, isTrue);
    expect(controller.loggedIn, isFalse);
    expect(sessions.stored, isNull);

    await controller.logout();
    expect(controller.partnerLoggedIn, isFalse);
  });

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
    expect(controller.error, 'رقم العضوية أو الهاتف أو الرمز السري غير صحيح.');
  });

  test('logout ends the server session before the tokens are deleted', () async {
    await controller.login('JVX-000042', '048291');
    await controller.logout();
    expect(sessions.log, ['revoke', 'clear']);
    expect(controller.loggedIn, isFalse);
  });

  const markerKey = 'jovx_member_signed_out_pending_v1';
  Future<bool> marker() async => (await SharedPreferences.getInstance()).getBool(markerKey) ?? false;

  test('a delete that fails once at logout is retried and leaves no marker', () async {
    await controller.login('JVX-000042', '048291');
    sessions.failClears = 1;

    await controller.logout();

    expect(sessions.log, ['revoke', 'clear', 'clear']);
    expect(sessions.stored, isNull);
    expect(controller.loggedIn, isFalse);
    expect(await marker(), isFalse);
  });

  test('a delete that fails twice at logout still signs out, without throwing, and leaves a marker', () async {
    await controller.login('JVX-000042', '048291');
    var gate = 0;
    controller.appGateNotifier.addListener(() => gate++);
    sessions.failClears = 2;

    await controller.logout();

    expect(sessions.log, ['revoke', 'clear', 'clear']);
    expect(sessions.stored, isNotNull, reason: 'the session is still on disk');
    expect(controller.loggedIn, isFalse);
    expect(controller.member, isNull);
    expect(gate, 1, reason: 'the app returns to sign-in');
    expect(await marker(), isTrue);
  });

  test('the next start with the marker deletes the session before using it', () async {
    SharedPreferences.setMockInitialValues({markerKey: true});
    sessions.stored = _springSession;

    await controller.boot();

    expect(sessions.log, ['clear']);
    expect(sessions.stored, isNull);
    expect(controller.loggedIn, isFalse);
    expect(members.calls, 0, reason: 'the stored session is never sent anywhere');
    expect(await marker(), isFalse);
  });

  test('a start where the delete fails again stays signed out and keeps the marker', () async {
    SharedPreferences.setMockInitialValues({markerKey: true});
    sessions.stored = _springSession;
    sessions.failClears = 1;

    await controller.boot();

    expect(sessions.stored, isNotNull);
    expect(controller.loggedIn, isFalse);
    expect(members.calls, 0);
    expect(await marker(), isTrue);
  });

  test('signing in removes the marker', () async {
    await controller.login('JVX-000042', '048291');
    sessions.failClears = 2;
    await controller.logout();
    expect(await marker(), isTrue);

    expect(await controller.login('JVX-000042', '048291'), isTrue);
    expect(await marker(), isFalse);
    expect(controller.loggedIn, isTrue);
    await controller.logout();

  });

  test('accepting a session after a start that could not delete the old one removes the marker', () async {
    SharedPreferences.setMockInitialValues({markerKey: true});
    sessions.stored = _springSession;
    sessions.failClears = 1;
    await controller.boot();
    expect(await marker(), isTrue);

    await controller.acceptMemberSession(_springSession);
    expect(await marker(), isFalse);
    expect(controller.loggedIn, isTrue);
    await controller.logout();
  });

  group('acceptMemberSession', () {
    test('stores a Spring session and opens the member area', () async {
      await controller.acceptMemberSession(_springSession);
      expect(sessions.stored, same(_springSession));
      expect(controller.loggedIn, isTrue);
      await controller.logout();
    });

    test('refuses a session the Spring API did not issue: nothing stored, nothing changed', () async {
      var notified = 0;
      controller.addListener(() => notified++);
      controller.appGateNotifier.addListener(() => notified++);

      for (final session in const [
        _supabaseSession,
        StoredSession(accessToken: 'access', refreshToken: ''),
        StoredSession(accessToken: 'access', refreshToken: 'r1.too-short'),
      ]) {
        await expectLater(
          controller.acceptMemberSession(session),
          throwsA(isA<JovxApiException>().having((e) => e.code, 'code', memberSignInUnavailableCode)),
        );
      }

      expect(sessions.log, isEmpty, reason: 'no write, no clear');
      expect(sessions.stored, isNull);
      expect(controller.loggedIn, isFalse);
      expect(notified, 0);
    });

    test('a refused session does not replace the member who is signed in', () async {
      await controller.login('JVX-000042', '048291');
      await expectLater(controller.acceptMemberSession(_supabaseSession), throwsA(isA<JovxApiException>()));
      expect(sessions.stored, same(_springSession));
      expect(controller.loggedIn, isTrue);
      await controller.logout();
    });

    test('the refusal has a message in every app language', () {
      expect(
        const JovxEntryStrings(JovxAppLanguage.ar).signInMethodUnavailable,
        'هذه الطريقة في الدخول غير متاحة في هذا الإصدار بعد.',
      );
      expect(
        const JovxEntryStrings(JovxAppLanguage.en).signInMethodUnavailable,
        'This sign-in method is not available in this version yet.',
      );
      expect(const JovxEntryStrings(JovxAppLanguage.ku).signInMethodUnavailable, isNotEmpty);
    });
  });

  group('partner favourites follow the signed-in account', () {
    late _Hearts hearts;
    late JovxController app;

    setUp(() {
      hearts = _Hearts(sessions)
        ..byAccount[_springSession.accessToken] = {'holder-partner'}
        ..byAccount[_familySession.accessToken] = {'family-partner'};
      app = _Controller(sessions, auth, members, null, hearts);
    });
    tearDown(() => app.dispose());

    test('the list is the signed-in account\'s own', () async {
      expect(app.partnerFavourites.signedIn, isFalse);
      await app.login('JVX-000042', '048291');
      expect(app.partnerFavourites.signedIn, isTrue);
      await app.partnerFavourites.load();
      expect(app.partnerFavourites.isFavourite('holder-partner'), isTrue);
      expect(hearts.reads, 1);
      await app.logout();
      expect(app.partnerFavourites.signedIn, isFalse);
    });

    test('signing out clears the hearts', () async {
      await app.login('JVX-000042', '048291');
      await app.partnerFavourites.load();
      expect(app.partnerFavourites.loaded, isTrue);
      await app.logout();
      expect(app.partnerFavourites.ids, isEmpty);
      expect(app.partnerFavourites.loaded, isFalse);
    });

    test('a family member signing in next never sees the holder\'s hearts', () async {
      await app.login('JVX-000042', '048291');
      await app.partnerFavourites.load();
      await app.logout();

      expect(await app.familyLogin('0911111111', '048291'), isTrue);
      expect(
        app.partnerFavourites.isFavourite('holder-partner'),
        isFalse,
        reason: 'not even before the family member\'s own list arrives',
      );
      await app.partnerFavourites.load();
      expect(app.partnerFavourites.ids, {'family-partner'});
      await app.logout();
    });

    test('another session accepted while signed in swaps the hearts too', () async {
      await app.login('JVX-000042', '048291');
      await app.partnerFavourites.load();
      expect(app.partnerFavourites.ids, {'holder-partner'});

      await app.acceptMemberSession(_familySession);
      expect(app.partnerFavourites.isFavourite('holder-partner'), isFalse);
      await app.partnerFavourites.load();
      expect(app.partnerFavourites.ids, {'family-partner'});
      await app.logout();
    });

    test('a session the server ended clears the hearts', () async {
      await app.login('JVX-000042', '048291');
      await app.partnerFavourites.load();
      sessions.stored = null;
      SessionManager.instance.clearMember();
      await Future<void>.delayed(Duration.zero);
      expect(app.loggedIn, isFalse);
      expect(app.partnerFavourites.ids, isEmpty);
    });
  });

  group('boot', () {
    test('a stored session the server rejects during validation means signed out', () async {
      sessions.stored = _springSession;
      // The API client clears the store when the refresh is refused, then the call fails.
      members.onMe = () => sessions.stored = null;

      await controller.boot();

      expect(members.calls, 1);
      expect(controller.loggedIn, isFalse);
      expect(controller.member, isNull);
      expect(controller.initializing, isFalse);
    });

    test('a validation that merely fails offline keeps the member signed in', () async {
      sessions.stored = _springSession;

      await controller.boot();

      expect(members.calls, 1);
      expect(controller.loggedIn, isTrue);
      expect(sessions.log, isEmpty);
      await controller.logout(); // stops the scheduled member refresh
    });

    test('a stored Supabase session is dropped locally and never validated against the API', () async {
      sessions.stored = _supabaseSession;

      await controller.boot();

      expect(controller.loggedIn, isFalse);
      expect(sessions.stored, isNull);
      expect(sessions.log, ['clear'], reason: 'cleared once, with no server call');
      expect(members.calls, 0);
      expect(
        controller.error,
        // Compared in the language boot() picked (Arabic unless the member chose another).
        JovxEntryStrings(controller.appLanguage).sessionExpired,
        reason: 'the sign-in screen says why the member is signed out',
      );
    });

    test('the language is Arabic until the member picks one, whatever the phone language is', () async {
      final dispatcher = TestWidgetsFlutterBinding.instance.platformDispatcher;
      dispatcher.localeTestValue = const Locale('en', 'US');
      addTearDown(dispatcher.clearLocaleTestValue);

      await controller.boot();
      expect(controller.appLanguage, JovxAppLanguage.ar);
    });

    test('a language picked before it was withdrawn falls back to Arabic, and stays saved', () async {
      final dispatcher = TestWidgetsFlutterBinding.instance.platformDispatcher;
      dispatcher.localeTestValue = const Locale('ar');
      addTearDown(dispatcher.clearLocaleTestValue);
      SharedPreferences.setMockInitialValues({'jovx_app_language': 'en'});

      await controller.boot();
      expect(controller.appLanguage, JovxAppLanguage.ar);
      expect((await SharedPreferences.getInstance()).getString('jovx_app_language'), 'en');
    });

    test('a stored Spring session survives boot', () async {
      SharedPreferences.setMockInitialValues({'jovx_member_role_isolation_v1': true});
      sessions.stored = _springSession;

      await controller.boot();

      expect(controller.loggedIn, isTrue);
      expect(members.calls, 0);
      expect(sessions.log, isEmpty);
      expect(controller.error, isEmpty);
      await controller.logout();
    });
  });

  group('a family account', () {
    test('signs in with its phone and opens the member area as a family account', () async {
      members.answer = _familySnapshot();

      expect(await controller.familyLogin('0911111111', '048291'), isTrue);
      expect(auth.familyCalls, ['0911111111']);
      expect(controller.loggedIn, isTrue);
      expect(controller.isFamilyAccount, isTrue, reason: 'known from the session before the profile loads');
      expect(controller.error, isEmpty);

      await controller.refreshMember();
      expect(members.calls, 1);
      expect(controller.member?.isFamily, isTrue);
      expect(controller.member?.memberNumber, 'JVX-000042');
      await controller.logout();
      expect(controller.isFamilyAccount, isFalse);
    });

    test('a card holder session is not a family account', () async {
      await controller.login('JVX-000042', '048291');
      expect(controller.isFamilyAccount, isFalse);
      await controller.logout();
    });

    test('family failures have their own messages and keep the user signed out', () async {
      const ar = JovxEntryStrings(JovxAppLanguage.ar);
      auth.next = const LoginFailure(LoginFailureReason.invalidCredentials);
      expect(await controller.familyLogin('0911111111', '000000'), isFalse);
      expect(controller.error, ar.familyLoginInvalidCredentials);
      expect(controller.loggedIn, isFalse);

      auth.next = const LoginFailure(LoginFailureReason.notAFamilyAccount);
      await controller.familyLogin('0911111111', '000000');
      expect(controller.error, ar.loginNotAFamilyAccount);

      auth.next = const LoginFailure(LoginFailureReason.notAMember);
      await controller.login('0911111111', '000000');
      expect(controller.error, ar.loginNotAMember);
      expect(controller.loggedIn, isFalse);
    });

    test('the shared sign-in opens a family account as a family account at once', () async {
      auth.familyOnLogin = true;
      members.answer = _familySnapshot();

      expect(await controller.login('0911111111', '048291'), isTrue);
      expect(controller.loggedIn, isTrue);
      expect(controller.partnerLoggedIn, isFalse);
      expect(controller.isFamilyAccount, isTrue, reason: 'right before the profile loads');
      await controller.logout();
    });

    test('the shared sign-in of a partner runs the partner push registration once', () async {
      var registrations = 0;
      controller = _Controller(sessions, auth, members, null, null, () async => registrations++);
      auth.account = SignedInAccount.partner;

      expect(await controller.login('0911111111', '048291'), isTrue);
      expect(controller.partnerLoggedIn, isTrue);
      expect(controller.loggedIn, isFalse);
      expect(registrations, 1);

      auth.account = SignedInAccount.member;
      await controller.logout();
      await controller.login('JVX-000042', '048291');
      expect(registrations, 1, reason: 'a card holder does not register partner push');
      await controller.logout();
    });

    test('a stored family session is validated with its own page at start and kept', () async {
      sessions.stored = _familySession;
      members.answer = _familySnapshot();

      await controller.boot();

      expect(members.calls, 1);
      expect(controller.loggedIn, isTrue);
      expect(controller.member?.isFamily, isTrue);
      expect(controller.isFamilyAccount, isTrue);
      expect(sessions.log, isEmpty, reason: 'the family session is not cleared');
      await controller.logout();
    });
  });
}
