import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/router/customer_home_navigation.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_partner_home.dart';

class LogoutRepo extends PartnerRepository {
  int logouts = 0;
  @override
  Future<void> logout() async {
    logouts++;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('partner back keeps session; explicit logout confirms and clears route', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey<NavigatorState>();
    final repo = LogoutRepo();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        builder: (context, child) => CustomerHomeNavigation(
          onHome: () => throw StateError('must not go to customer home'),
          onLogin: () => key.currentState!.popUntil((r) => r.isFirst),
          child: child!,
        ),
        home: const Scaffold(body: Text('شاشة الدخول الأساسية')),
      ),
    );
    key.currentState!.push(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerShell(home: FakePartnerHome(), repository: repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The system back button does not sign the partner out.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('هل أنت متأكد من تسجيل الخروج؟'), findsNothing);
    expect(repo.logouts, 0);

    // Account page from the top bar, then the sign-out button.
    await tester.tap(find.byKey(const Key('member-bar-account')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('partner-sign-out')), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('partner-sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('هل أنت متأكد من تسجيل الخروج؟'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(repo.logouts, 0);

    await tester.tap(find.byKey(const Key('partner-sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الخروج'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(repo.logouts, 1);
    expect(find.text('شاشة الدخول الأساسية'), findsOneWidget);
    expect(find.byType(PartnerShell), findsNothing);
  });

  test('member logout clears both stored roles and disables guest gate', () async {
    final app = JovxController();
    const session = StoredSession(accessToken: 'token', refreshToken: 'refresh', expiresAt: 4102444800);
    await app.sessions.writeMember(session);
    await app.sessions.writePartner(session);
    await app.logout();
    expect(app.guest, false);
    expect(app.loggedIn, false);
    expect(await app.sessions.readMember(), isNull);
    expect(await app.sessions.readPartner(), isNull);
    app.dispose();
  });
}
