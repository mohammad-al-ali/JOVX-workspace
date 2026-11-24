import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/auth/admin_login_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/dashboard_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_work_controller.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'admin_commerce_phase3_test.dart';

class FocusLoginFixture extends CommerceWorkspaceFixture {
  String? receivedUsername, receivedPassword;
  @override
  Future<Map<String, dynamic>> orders({String section = 'all'}) async => {
    "orders": [],
  };
  @override
  Future<Map<String, dynamic>> support({String status = ""}) async => {
    "rows": [],
  };
  @override
  Future<AdminLoginResult> login({
    required String identifier,
    required String pin,
  }) async {
    receivedUsername = identifier;
    receivedPassword = pin;
    return const AdminLoginResult(
      identity: AdminIdentity(
        role: 'super_admin',
        userId: 'fixture',
        username: 'DH1',
        focus: AdminFocus.grocery,
      ),
      overview: {},
    );
  }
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
  testWidgets(
    'username login accepts a long password without six-digit truncation',
    (tester) async {
      final repo = FocusLoginFixture();
      AdminLoginResult? result;
      await showWorkspace(
        tester,
        AdminLoginScreen(repository: repo, onLoggedIn: (v) => result = v),
      );
      await tester.enterText(find.byType(TextField).first, 'dh1');
      await tester.enterText(
        find.byType(TextField).last,
        'Long-test-password-24',
      );
      await tester.tap(find.text('دخول الإدارة'));
      await tester.pumpAndSettle();
      expect(repo.receivedUsername, 'dh1');
      expect(repo.receivedPassword, 'Long-test-password-24');
      expect(result?.identity.username, 'DH1');
    },
  );
  testWidgets('weak username password is rejected before a network call', (
    tester,
  ) async {
    final repo = FocusLoginFixture();
    await showWorkspace(
      tester,
      AdminLoginScreen(repository: repo, onLoggedIn: (_) {}),
    );
    await tester.enterText(find.byType(TextField).first, 'SC4');
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('دخول الإدارة'));
    await tester.pumpAndSettle();
    expect(repo.receivedUsername, isNull);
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
        expect(
          key.currentState!.selected,
          focus == AdminFocus.membershipSupport
              ? HomeWorkSection.support
              : focus == AdminFocus.grocery
              ? HomeWorkSection.grocery
              : focus == AdminFocus.commerce
              ? HomeWorkSection.generalStore
              : HomeWorkSection.store,
        );
        for (final section in HomeWorkSection.values) {
          expect(find.widgetWithText(ChoiceChip, section.label), findsNothing);
        }
        expect(find.textContaining('مسؤول ${focus.username}'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
  testWidgets(
    'commerce focus starts the assigned section and allows switching to another',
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
      expect(repo.calls.contains('grocery-overview'), isTrue);
      final partners = find.widgetWithText(ChoiceChip, 'الشركاء');
      await tester.ensureVisible(partners);
      await tester.tap(partners);
      await tester.pumpAndSettle();
      expect(repo.calls.any((s) => s.startsWith('partners:')), isTrue);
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
}
