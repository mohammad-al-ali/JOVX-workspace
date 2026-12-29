import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/access/admin_feature_visibility.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/domain/admin_notifications.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_notification_bell.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'package:jovx_admin_flutter/features/daily_rewards/daily_rewards_admin_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/dashboard_screen.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_admin_screen.dart';
import 'package:jovx_admin_flutter/features/partners/partners_screen.dart';
import 'package:jovx_admin_flutter/features/points/points_control_screen.dart';
import 'package:jovx_admin_flutter/features/records/records_hub_screen.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/presentation/renewal_request_providers.dart';
import 'package:jovx_admin_flutter/features/rewards/rewards_admin_screen.dart';
import 'package:jovx_admin_flutter/features/shell/admin_shell.dart';
import 'package:jovx_admin_flutter/features/support/support_providers.dart';

import 'admin_commerce_phase3_test.dart';
import 'admin_home_phase1_test.dart';
import 'admin_rewards_phase4_test.dart';
import 'features/support/support_fakes.dart';
import 'support/fake_renewal_requests.dart';
import 'package:jovx_admin_flutter/features/product_review/product_review_providers.dart';
import 'support/fake_product_review.dart';

const _unavailable = 'هذه الوجهة غير متاحة ضمن صلاحيات الحساب.';

class _HomeFixture extends RewardsWorkspaceFixture {
  @override
  Future<Map<String, dynamic>> orders({String section = 'all'}) async => {
    'orders': <Map<String, dynamic>>[],
  };
}

AdminNotice _notice(String actionType) => AdminNotice(
  id: actionType,
  kind: 'old',
  title: 'إشعار قديم',
  body: '',
  read: false,
  createdAt: DateTime(2026, 9, 1),
  actionType: actionType,
  actionValue: '',
);

Future<HomeRepository> _showShell(WidgetTester tester) async {
  final repo = HomeRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        adminSupportRepositoryProvider.overrideWithValue(repo.supportTickets),
      ],
      child: MaterialApp(
        theme: buildAdminTheme(),
        home: AdminShell(
          repository: repo,
          identity: const AdminIdentity(role: 'super_admin', userId: 'admin'),
          initialOverview: const {'stats': <String, dynamic>{}},
          onLogout: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

/// The same path a tapped push takes: payload, destination, shell.
Future<void> _tapNotice(WidgetTester tester, String actionType) async {
  tester
      .widget<AdminNotificationBell>(find.byType(AdminNotificationBell))
      .onOpenNotice(_notice(actionType));
  await tester.pumpAndSettle();
}

void main() {
  for (final actionType in [
    'grocery_orders',
    'grocery_management',
    'daily_rewards',
    'rewards',
  ]) {
    testWidgets('a push about hidden "$actionType" does not open it', (
      tester,
    ) async {
      final repo = await _showShell(tester);
      await _tapNotice(tester, actionType);

      expect(find.text(_unavailable), findsOneWidget);
      expect(find.byType(GroceryAdminScreen), findsNothing);
      expect(find.byType(GroceryManagementScreen), findsNothing);
      expect(find.byType(DailyRewardsAdminScreen), findsNothing);
      expect(find.byType(RewardsAdminScreen), findsNothing);
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(repo.groceries, 0);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final actionType in ['activation_codes', 'membership_review']) {
    testWidgets('a push about deleted "$actionType" stays on home', (
      tester,
    ) async {
      await _showShell(tester);
      await _tapNotice(tester, actionType);

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(
        Navigator.of(tester.element(find.byType(AdminShell))).canPop(),
        isFalse,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('commerce hub carries sponsored ads and no hidden chips', (
    tester,
  ) async {
    final repo = RewardsWorkspaceFixture();
    await showWorkspace(
      tester,
      CommerceHubScreen(
        repository: repo,
        capabilities: AdminCapabilities.forRole('super_admin'),
        onOpenDestination: (_) async {},
      ),
    );
    Finder chip(String label) => find.widgetWithText(ChoiceChip, label);
    expect(chip('الحملات الإعلانية'), findsOneWidget);
    expect(
      chip('النقاط'),
      AdminFeatureVisibility.pointsSettings ? findsOneWidget : findsNothing,
    );
    expect(
      chip('المتجر العام'),
      AdminFeatureVisibility.generalStore ? findsOneWidget : findsNothing,
    );
    for (final hidden in [
      'دكان الحارة',
      'امسح واربح',
      'السحوبات',
      'شاهد واربح',
    ]) {
      expect(chip(hidden), findsNothing);
    }
    expect(repo.calls, isNot(contains('points')));
  });

  testWidgets('the unsaved points switch survives another chip and a sync', (
    tester,
  ) async {
    final repo = RewardsWorkspaceFixture();
    final key = GlobalKey<CommerceHubScreenState>();
    await showWorkspace(
      tester,
      CommerceHubScreen(
        key: key,
        repository: repo,
        capabilities: AdminCapabilities.forRole('super_admin'),
        onOpenDestination: (_) async {},
      ),
    );
    Future<void> open(String label) async {
      final chip = find.widgetWithText(ChoiceChip, label);
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    await open('النقاط');
    expect(find.byType(PointsControlScreen), findsOneWidget);
    key.currentState!.pointsKey.currentState!.enabled = false;
    await open('الشركاء');
    expect(find.byType(PointsControlScreen), findsNothing);
    await open('النقاط');
    await key.currentState!.refresh();
    await tester.pumpAndSettle();
    expect(key.currentState!.pointsKey.currentState!.enabled, isFalse);
    expect(repo.configSaves, 0);
  }, skip: !AdminFeatureVisibility.pointsSettings);

  testWidgets('records hub links no hidden or deleted records', (tester) async {
    await showWorkspace(
      tester,
      RecordsHubScreen(
        repository: RewardsWorkspaceFixture(),
        capabilities: AdminCapabilities.forRole('super_admin'),
      ),
    );
    expect(find.text('دكان الحارة'), findsNothing);
    expect(find.text('المكافآت'), findsNothing);

    await tester.enterText(find.byType(TextField), 'العضوية');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('record-membership_renewals')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('record-membership_applications')),
      findsNothing,
    );
    await tester.enterText(find.byType(TextField), 'الحملات');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('record-ads')), findsNothing);
  });

  testWidgets('partners screen offers no partner gifts', (tester) async {
    await showWorkspace(
      tester,
      PartnersScreen(repository: RewardsWorkspaceFixture()),
    );
    await tester.tap(find.byKey(const Key('search-tools')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('partner-add')), findsOneWidget);
    expect(find.text('هدايا الشركاء الشهرية'), findsNothing);
  });

  testWidgets('administrator home shows and fetches nothing hidden', (
    tester,
  ) async {
    final repo = _HomeFixture();
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminSupportRepositoryProvider.overrideWithValue(
            FakeAdminSupportRepository(),
          ),
          renewalRequestRepositoryProvider.overrideWithValue(
            FakeRenewalRequests(),
          ),
          productReviewRepositoryProvider.overrideWithValue(FakeProductReview()),
        ],
        child: MaterialApp(
          theme: buildAdminTheme(),
          home: Scaffold(
            body: DashboardScreen(
              repository: repo,
              capabilities: AdminCapabilities.forRole('super_admin'),
              focus: AdminFocus.administratorOne,
              active: false,
              onOpenDestination: (_) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final gone in [
      'دكان الحارة',
      'امسح واربح',
      'شاهد واربح',
      'السحوبات',
      'إعدادات الدكان',
      'طلبات العضوية الجديدة',
      'إضافة عضو · رمز تفعيل',
      'رموز التفعيل',
    ]) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    expect(find.text('طلبات تجديد العضوية'), findsOneWidget);
    for (final call in ['ads', 'daily', 'draws']) {
      expect(repo.calls, isNot(contains(call)));
    }
    expect(repo.calls.where((c) => c.startsWith('grocery')), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
