import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/core/localization/jovx_partner_auth_strings.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_auth_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_models.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_workspace_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_dashboard_screen.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '_partner_test_support.dart';

class _Auth implements PartnerAuthRepository {
  _Auth(this.sessions);
  final PartnerSessions sessions;
  final calls = <String>[];
  PartnerLoginFailure? next;
  int logouts = 0;

  @override
  Future<void> login({required String phone, required String pin}) async {
    calls.add('$phone/$pin');
    if (next != null) throw next!;
    sessions.stored = StoredSession(accessToken: 'a', refreshToken: springRefresh('x'));
  }

  @override
  Future<void> logout() async {
    logouts++;
    await sessions.clearPartner();
  }
}

class _Workspace implements PartnerWorkspaceRepository {
  Object? error;
  String role = 'owner';

  @override
  Future<PartnerMe> load({int transactionLimit = 12}) async {
    if (error != null) throw error!;
    return PartnerMe.fromJson({
      'active_assignment': {
        'role': role,
        'partner': {'id': 'p', 'name': 'متجر التجربة'},
        'branch': {'name': 'الحسكة'},
      },
    });
  }
}

void main() {
  late PartnerSessions sessions;
  late _Auth auth;
  late _Workspace workspace;
  late PartnerRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    sessions = PartnerSessions();
    auth = _Auth(sessions);
    workspace = _Workspace();
    repository = PartnerRepository(sessions: sessions, auth: auth, workspace: workspace);
  });

  Future<void> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: PartnerLoginScreen(repository: repository)));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, {String phone = '0911111111', String pin = '048291'}) async {
    await tester.enterText(find.byType(TextField).at(0), phone);
    await tester.enterText(find.byType(TextField).at(1), pin);
    await tester.tap(find.text(JovxPartnerAuthStrings.signIn));
    await tester.pumpAndSettle();
  }

  testWidgets('a valid sign-in goes straight to the dashboard, with no PIN-change step', (tester) async {
    await open(tester);
    await submit(tester, phone: '0911 111 111', pin: '048291');

    expect(auth.calls, ['0911111111/048291']);
    expect(find.byType(PartnerDashboardScreen), findsOneWidget);
    expect(find.text('متجر التجربة'), findsOneWidget, reason: 'the partner name comes from the workspace answer');
  });

  testWidgets('input that cannot be a phone or a six-digit PIN is refused before any request', (tester) async {
    await open(tester);
    await submit(tester, phone: '123', pin: '048291');
    expect(find.text(JovxPartnerAuthStrings.invalidPhone), findsOneWidget);
    await submit(tester, phone: '0911111111', pin: '1234');
    expect(find.text(JovxPartnerAuthStrings.invalidPin), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('every refusal shows its Arabic message and stays on the screen', (tester) async {
    await open(tester);
    final cases = <PartnerLoginFailure, String>{
      const PartnerLoginFailure(PartnerLoginFailureReason.invalidCredentials): JovxPartnerAuthStrings.invalidCredentials,
      const PartnerLoginFailure(PartnerLoginFailureReason.notAPartner): JovxPartnerAuthStrings.notAPartner,
      const PartnerLoginFailure(PartnerLoginFailureReason.network): JovxPartnerAuthStrings.network,
      const PartnerLoginFailure(PartnerLoginFailureReason.locked, retryAfter: Duration(minutes: 15)): JovxPartnerAuthStrings.locked(15),
      const PartnerLoginFailure(PartnerLoginFailureReason.rateLimited, retryAfter: Duration(seconds: 61)): JovxPartnerAuthStrings.rateLimited(2),
    };
    for (final entry in cases.entries) {
      auth.next = entry.key;
      await submit(tester);
      expect(find.text(entry.value), findsOneWidget, reason: entry.key.reason.name);
      expect(find.byType(PartnerDashboardScreen), findsNothing);
    }
    expect(sessions.stored, isNull);
  });

  testWidgets('a session left by the old server is dropped locally and the form stays', (tester) async {
    sessions.stored = const StoredSession(accessToken: 'supabase-jwt', refreshToken: 'opaque');
    await open(tester);
    expect(sessions.stored, isNull);
    expect(find.byType(PartnerDashboardScreen), findsNothing);
  });

  testWidgets('a stored Spring session opens the dashboard without signing in again', (tester) async {
    sessions.stored = StoredSession(accessToken: 'a', refreshToken: springRefresh('x'));
    await open(tester);
    expect(find.byType(PartnerDashboardScreen), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('a screen that has not moved shows the Arabic notice, and the dashboard stays signed in', (tester) async {
    sessions.stored = StoredSession(accessToken: 'a', refreshToken: springRefresh('x'));
    await open(tester);
    // The wallet card and the weekly harvest still call the old server: they fail
    // with the clean message, the dashboard itself loaded.
    expect(find.text('متجر التجربة'), findsOneWidget);
    expect(find.text(JovxPartnerAuthStrings.featureNotMigrated), findsWidgets);
    expect(sessions.stored, isNotNull);
    expect(auth.logouts, 0);
  });

  testWidgets('a session the server refuses returns the partner to the sign-in', (tester) async {
    sessions.stored = StoredSession(accessToken: 'a', refreshToken: springRefresh('x'));
    workspace.error = JovxApiException('AUTH_REQUIRED');
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: PartnerDashboardScreen(repository: repository)));
    await tester.pumpAndSettle();
    expect(auth.logouts, 1);
    expect(sessions.stored, isNull);
  });
}
