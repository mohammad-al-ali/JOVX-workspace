import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/app_update/presentation/app_update_controller.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_locale.dart';
import 'package:jovx_flutter_clean/core/storage/app_cache.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/auth/domain/member_auth_repository.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/device_unlock/domain/device_unlock.dart';
import 'package:jovx_flutter_clean/features/home/data/home_bootstrap_repository.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/member_location/domain/member_place.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_shell.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';
import 'package:jovx_flutter_clean/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _springRefresh = 'r1.${'A' * 43}';
final _familyToken =
    'h.${base64Url.encode(utf8.encode(jsonEncode({'iss': 'jovx', 'sub': 'f-1', 'role': 'FAMILY_MEMBER'}))).replaceAll('=', '')}.s';

class _Sessions extends SessionStore {
  StoredSession? member;
  StoredSession? partner;

  @override
  StoredSession? get currentMember => member;
  @override
  int get memberGeneration => 0;
  @override
  String? get memberIdentity => member?.accessToken;
  @override
  Future<StoredSession?> readMember() async => member;
  @override
  Future<void> writeMember(StoredSession session, {int? expectedGeneration}) async => member = session;
  @override
  Future<void> clearMember() async => member = null;
  @override
  StoredSession? get currentPartner => partner;
  @override
  Future<StoredSession?> readPartner() async => partner;
  @override
  Future<void> clearPartner() async => partner = null;
}

/// Answers the shared sign-in the way the server does: the role decides the slot.
class _Auth implements MemberAuthRepository {
  _Auth(this.sessions);
  final _Sessions sessions;
  String role = 'MEMBER';
  final identifiers = <String>[];

  @override
  Future<SignedInAccount> login({required String identifier, required String pin}) async {
    identifiers.add(identifier);
    if (role == 'PARTNER') {
      sessions.partner = StoredSession(accessToken: 'p', refreshToken: _springRefresh);
      return SignedInAccount.partner;
    }
    sessions.member = StoredSession(
      accessToken: role == 'FAMILY_MEMBER' ? _familyToken : 'm',
      refreshToken: _springRefresh,
    );
    return SignedInAccount.member;
  }

  @override
  Future<SignedInAccount> cardLogin({required String cardCode, required String pin}) =>
      login(identifier: cardCode, pin: pin);

  @override
  Future<void> familyLogin({required String phone, required String pin}) async => fail('not used');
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
  Future<HomeBootstrapSnapshot> load() async => throw StateError('offline');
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

/// No update check: this test is about signing in, not the store.
class _NoUpdateCheck extends AppUpdateController {
  @override
  Future<void> check({bool force = false}) async {}
}

class _Device implements DeviceUnlock {
  @override
  Future<DeviceUnlockResult> unlock(String reason) async => DeviceUnlockResult.unavailable;
}

class _Controller extends JovxController {
  _Controller(_Sessions sessions, _Auth auth, this.partnerPushes)
      : super(
          memberPlaces: _Places(),
          sessions: sessions,
          cache: _Cache(),
          memberRepo: _Members(),
          homeBootstrapRepo: _Home(),
          memberAuth: auth,
          onPartnerSignedIn: () async {
            partnerPushes.add('registered');
          },
        ) {
    initializing = false;
    onboardingCompleted = true;
  }

  final List<String> partnerPushes;

  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;
}

void main() {
  late _Sessions sessions;
  late _Auth auth;
  late _Controller controller;
  final pushes = <String>[];
  const ar = JovxEntryStrings(JovxAppLanguage.ar);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sessions = _Sessions();
    auth = _Auth(sessions);
    pushes.clear();
    controller = _Controller(sessions, auth, pushes);
  });

  /// Login screen -> other options -> «phone sign-in».
  Future<void> openPhoneForm(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [appUpdateControllerProvider.overrideWith(_NoUpdateCheck.new)],
      child: JovxApp(controller: controller, deviceUnlock: _Device()),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text(ar.otherLoginOptions));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text(ar.phoneLogin).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// Opens the phone form, then submits the fields.
  Future<void> signIn(WidgetTester tester, String identifier) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await openPhoneForm(tester);
    await tester.enterText(find.byType(TextField).at(0), identifier);
    await tester.enterText(find.byType(TextField).at(1), '048291');
    await tester.tap(find.text(ar.memberLogin));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('a partner signs in on the shared screen and lands in the partner area with push registered', (tester) async {
    auth.role = 'PARTNER';
    await signIn(tester, '0911111111');

    expect(auth.identifiers, ['0911111111']);
    expect(controller.partnerLoggedIn, isTrue);
    expect(find.byType(PartnerShell), findsOneWidget);
    expect(pushes, ['registered']);
  });

  testWidgets('the sign-in button stays above the open keyboard', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openPhoneForm(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 380);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text(ar.memberLogin), findsOneWidget);
    expect(tester.getRect(find.text(ar.memberLogin)).bottom, lessThanOrEqualTo(900 - 380));
    tester.view.resetViewInsets();
    await _settle(tester);
  });

  testWidgets('a membership number is sent as typed, not checked as a phone', (tester) async {
    await signIn(tester, 'JVX-000042');

    expect(auth.identifiers, ['JVX-000042']);
    expect(controller.loggedIn, isTrue);
    expect(pushes, isEmpty);
    await _settle(tester);
  });

  testWidgets('an error left by another screen, such as a suspended card, is not shown on the phone form', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    controller.error = ar.cardLoginSuspended;
    await openPhoneForm(tester);

    expect(find.text(ar.memberLogin), findsOneWidget);
    expect(find.text(ar.cardLoginSuspended), findsNothing);
    await _settle(tester);
  });

  testWidgets('a family member signs in on the shared screen and lands in the member area as a family account', (tester) async {
    auth.role = 'FAMILY_MEMBER';
    await signIn(tester, '0922222222');

    expect(controller.loggedIn, isTrue);
    expect(controller.partnerLoggedIn, isFalse);
    expect(controller.isFamilyAccount, isTrue);
    expect(find.byType(PartnerShell), findsNothing);
    expect(find.text(ar.phoneLogin), findsNothing, reason: 'the sign-in screens are gone');
    expect(pushes, isEmpty);
    await _settle(tester);
  });
}

/// The member area starts a few delayed tasks; let them run before the tree goes.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 20));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 20));
}
