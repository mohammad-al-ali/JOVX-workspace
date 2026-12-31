import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_locale.dart';
import 'package:jovx_flutter_clean/core/storage/app_cache.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/auth/domain/member_auth_repository.dart';
import 'package:jovx_flutter_clean/features/auth/presentation/family_access_screen.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/data/home_bootstrap_repository.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/member_location/domain/member_place.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Sessions extends SessionStore {
  StoredSession? stored;

  @override
  StoredSession? get currentMember => stored;
  @override
  int get memberGeneration => 0;
  @override
  String? get memberIdentity => stored?.accessToken;
  @override
  Future<StoredSession?> readMember() async => stored;
  @override
  Future<void> writeMember(StoredSession session, {int? expectedGeneration}) async => stored = session;
  @override
  Future<StoredSession?> readPartner() async => null;
  @override
  Future<void> clearPartner() async {}
  @override
  Future<void> clearMember() async => stored = null;
}

class _Auth implements MemberAuthRepository {
  _Auth(this.sessions);
  final _Sessions sessions;
  final calls = <String>[];
  LoginFailure? next;

  @override
  Future<SignedInAccount> cardLogin({required String cardCode, required String pin}) =>
      login(identifier: cardCode, pin: pin);

  @override
  Future<void> familyLogin({required String phone, required String pin}) async {
    calls.add('$phone/$pin');
    if (next != null) throw next!;
    sessions.stored = StoredSession(accessToken: 'family-access', refreshToken: 'r1.${'A' * 43}');
  }

  @override
  Future<SignedInAccount> login({required String identifier, required String pin}) async => fail('member sign-in is not used here');

  @override
  Future<void> logout() async {}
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

class _Places implements MemberPlaceStore {
  @override
  Future<MemberPlace?> read() async => null;
  @override
  Future<void> write(MemberPlace place) async {}
  @override
  Future<void> clear() async {}
}

class _Controller extends JovxController {
  _Controller(_Sessions sessions, _Auth auth)
      : super(
          memberPlaces: _Places(),
          sessions: sessions,
          cache: _Cache(),
          memberRepo: _Members(),
          homeBootstrapRepo: _Home(),
          memberAuth: auth,
        );
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;
}

void main() {
  late _Sessions sessions;
  late _Auth auth;
  late JovxController controller;
  const ar = JovxEntryStrings(JovxAppLanguage.ar);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sessions = _Sessions();
    auth = _Auth(sessions);
    controller = _Controller(sessions, auth);
  });
  tearDown(() => controller.dispose());

  /// The sign-in screen pushed over a first route, as the login screen opens it.
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => FamilyAccessScreen(controller: controller)),
            ),
            child: const Text('first'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('first'));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, String phone, String pin) async {
    await tester.enterText(find.byKey(const Key('family-sign-in-phone')), phone);
    await tester.enterText(find.byKey(const Key('family-sign-in-pin')), pin);
    await tester.tap(find.byKey(const Key('family-sign-in-submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('asks for the phone and PIN only, with no activation code', (tester) async {
    await open(tester);

    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text(ar.familySignInPhone), findsOneWidget);
    expect(find.text(ar.familySignInPin), findsOneWidget);
    expect(find.textContaining('كود'), findsNothing);
    expect(find.textContaining('تفعيل'), findsNothing);
    expect(find.text(ar.familySignInForgotPin), findsOneWidget);
  });

  testWidgets('an incomplete form is refused before anything is sent', (tester) async {
    await open(tester);
    await submit(tester, '0911111111', '123');

    expect(auth.calls, isEmpty);
    expect(find.text(ar.familySignInIncomplete), findsOneWidget);
  });

  testWidgets('a successful sign-in returns to the first route signed in', (tester) async {
    await open(tester);
    await submit(tester, ' 0911111111 ', '048291');

    expect(auth.calls, ['0911111111/048291']);
    expect(controller.loggedIn, isTrue);
    expect(find.byType(FamilyAccessScreen), findsNothing);
    expect(find.text('first'), findsOneWidget);
    await controller.logout();
  });

  testWidgets('a refused sign-in shows the reason and stays on the screen', (tester) async {
    auth.next = const LoginFailure(LoginFailureReason.invalidCredentials);
    await open(tester);
    await submit(tester, '0911111111', '000000');

    expect(controller.loggedIn, isFalse);
    expect(find.byType(FamilyAccessScreen), findsOneWidget);
    expect(find.text(ar.familyLoginInvalidCredentials), findsOneWidget);
  });

  testWidgets('an error left by another screen is not shown on opening', (tester) async {
    controller.error = 'old error';
    await open(tester);
    expect(find.byKey(const Key('family-sign-in-error')), findsNothing);
  });
}
