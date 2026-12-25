import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/access/admin_feature_visibility.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/auth/admin_login_screen.dart';
import 'package:jovx_admin_flutter/features/auth/data/admin_auth_repository.dart';
import 'package:jovx_admin_flutter/features/dashboard/dashboard_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_work_controller.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'package:jovx_admin_flutter/features/store_categories/presentation/store_categories_strings.dart';
import 'admin_commerce_phase3_test.dart';

class FocusLoginFixture extends CommerceWorkspaceFixture {
  @override
  Future<Map<String, dynamic>> orders({String section = 'all'}) async => {
    "orders": [],
  };
}

class _Auth implements AdminAuthRepository {
  @override
  Future<Set<String>> authorities() async => const {};
  String? receivedUsername, receivedPin;
  AdminSignInFailureReason? failure;
  @override
  Future<AdminIdentity?> restore() async => null;
  @override
  Future<AdminIdentity> signIn({
    required String username,
    required String pin,
  }) async {
    receivedUsername = username;
    receivedPin = pin;
    if (failure != null) throw AdminSignInFailure(failure!);
    return const AdminIdentity(role: 'super_admin', userId: 'fixture');
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  test(
    'server focus is presentation only and legacy focuses and both administrators retain every capability',
    () {
      for (final focus in AdminFocus.values) {
        final identity = AdminIdentity.fromOverview({
          'admin': {
            'role': 'super_admin',
            'user_id': 'id',
            'login_username': focus.username,
            'focus_area': focus.wire,
          },
        });
        expect(identity.focus, focus);
        expect(identity.username, focus.username);
        expect(identity.isAllowed, isTrue);
        final caps = AdminCapabilities.forRole(identity.role);
        for (final capability in AdminCapability.values) {
          expect(caps.allows(capability), isTrue);
        }
      }
      expect(
        AdminIdentity.fromOverview({
          'admin': {
            'role': 'support',
            'user_id': 'id',
            'focus_area': 'grocery',
          },
        }).role,
        'support',
      );
      expect(AdminFocus.parse('unexpected'), isNull);
    },
  );
  testWidgets('login sends the username and the six-digit PIN to the server', (
    tester,
  ) async {
    final auth = _Auth();
    AdminLoginResult? result;
    await showWorkspace(
      tester,
      AdminLoginScreen(auth: auth, onLoggedIn: (v) => result = v),
    );
    await tester.enterText(find.byType(TextField).first, 'dh1');
    // Typed on an Arabic keyboard: the server gets Latin digits.
    await tester.enterText(find.byType(TextField).last, '١٢٣٤٥٦');
    await tester.tap(find.text('دخول الإدارة'));
    await tester.pumpAndSettle();
    expect(auth.receivedUsername, 'dh1');
    expect(auth.receivedPin, '123456');
    expect(result?.identity.role, 'super_admin');
  });
  testWidgets('a PIN that is not six digits is refused before a network call', (
    tester,
  ) async {
    final auth = _Auth();
    await showWorkspace(
      tester,
      AdminLoginScreen(auth: auth, onLoggedIn: (_) {}),
    );
    await tester.enterText(find.byType(TextField).first, 'SC4');
    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.tap(find.text('دخول الإدارة'));
    await tester.pumpAndSettle();
    expect(auth.receivedUsername, isNull);
    expect(find.text('أدخل اسم المستخدم والرمز السري (6 أرقام).'), findsOneWidget);
  });
  testWidgets('a refused sign-in says why', (tester) async {
    final auth = _Auth()..failure = AdminSignInFailureReason.notStaff;
    await showWorkspace(
      tester,
      AdminLoginScreen(auth: auth, onLoggedIn: (_) {}),
    );
    await tester.enterText(find.byType(TextField).first, 'member');
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('دخول الإدارة'));
    await tester.pumpAndSettle();
    expect(find.text('هذا الحساب ليس حساب إدارة.'), findsOneWidget);
  });
  testWidgets(
    'focus opens the assigned queue without selectors and retains capabilities',
    (tester) async {
      for (final focus in AdminFocus.values) {
        final key = GlobalKey<DashboardScreenState>();
        await showWorkspace(
          tester,
          DashboardScreen(
            key: key,
            repository: FocusLoginFixture(),
            capabilities: AdminCapabilities.forRole('super_admin'),
            focus: focus,
            active: false,
          ),
        );
        // The points store has no queue on Home any more (null). The other
        // accounts open the general store queue, and the support queue while
        // that store is hidden; grocery is hidden too.
        expect(
          key.currentState!.selected,
          focus == AdminFocus.pointsStore
              ? isNull
              : focus == AdminFocus.membershipSupport ||
                    !AdminFeatureVisibility.generalStore
              ? HomeWorkSection.support
              : HomeWorkSection.generalStore,
        );
        for (final section in HomeWorkSection.values) {
          expect(find.widgetWithText(ChoiceChip, section.label), findsNothing);
        }
        expect(
          find.textContaining('مسؤول ${focus.username}'),
          focus.showsBanner ? findsOneWidget : findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
  testWidgets(
    'a focus on a hidden section starts on partners and can switch',
    (tester) async {
      final repo = CommerceWorkspaceFixture();
      await showWorkspace(
        tester,
        AdminFocusScope(
          focus: AdminFocus.grocery,
          child: CommerceHubScreen(
            repository: repo,
            capabilities: AdminCapabilities.forRole('super_admin'),
            onOpenDestination: (_) async {},
          ),
        ),
      );
      expect(repo.calls, ['partners:::1']);
      expect(find.widgetWithText(ChoiceChip, 'دكان الحارة'), findsNothing);
      expect(
        find.widgetWithText(ChoiceChip, 'المتجر العام'),
        AdminFeatureVisibility.generalStore ? findsOneWidget : findsNothing,
      );
      final other = find.widgetWithText(
        ChoiceChip,
        StoreCategoriesStrings.tab,
      );
      await tester.ensureVisible(other);
      await tester.tap(other);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(other).selected, isTrue);
    },
  );
  testWidgets('assigned quick action retains the exact existing destination', (
    tester,
  ) async {
    final opened = <AdminRouteIntent>[];
    await showWorkspace(
      tester,
      DashboardScreen(
        repository: FocusLoginFixture(),
        capabilities: AdminCapabilities.forRole('super_admin'),
        focus: AdminFocus.commerce,
        active: false,
        onOpenDestination: (v) async {
          opened.add(v);
        },
      ),
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'الشركاء'));
    await tester.pumpAndSettle();
    expect(opened.single.destination, AdminDestinationId.partners);
  });
  testWidgets('Home offers no points store work section to anyone', (tester) async {
    expect(HomeWorkSection.values.map((s) => s.label), isNot(contains('متجر النقاط')));
    for (final focus in [AdminFocus.administratorOne, AdminFocus.pointsStore]) {
      await showWorkspace(
        tester,
        DashboardScreen(
          repository: FocusLoginFixture(),
          capabilities: AdminCapabilities.forRole('super_admin'),
          focus: focus,
          active: false,
        ),
      );
      expect(find.text('طلبات متجر النقاط التي تحتاج متابعة'), findsNothing);
      expect(
        find.byKey(const Key('points-store-home-note')),
        focus == AdminFocus.pointsStore ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
