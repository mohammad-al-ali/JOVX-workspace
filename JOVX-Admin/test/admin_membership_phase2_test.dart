import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/state/admin_overview_controller.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/cards/card_stock_providers.dart';
import 'package:jovx_admin_flutter/features/members/member_directory_providers.dart';
import 'package:jovx_admin_flutter/features/members/member_management_hub.dart';
import 'package:jovx_admin_flutter/features/members/renewal_review_screen.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/presentation/renewal_request_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'support/fake_card_stock.dart';
import 'support/fake_member_directory.dart';
import 'support/fake_renewal_requests.dart';

/// The legacy repository of the overview: the hub's own sections never ask it.
class MemberWorkspaceFixture implements AdminRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected ${invocation.memberName}');
}

/// The Spring repositories every test screen reads.
var renewalRequests = FakeRenewalRequests();
var members = FakeMemberDirectory();
var cards = FakeCardStock();

Future<void> show(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    ProviderScope(overrides: [
      renewalRequestRepositoryProvider.overrideWithValue(renewalRequests),
      memberDirectoryRepositoryProvider.overrideWithValue(members),
      cardStockRepositoryProvider.overrideWithValue(cards),
    ], child: MaterialApp(
      theme: buildAdminTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    )),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    renewalRequests = FakeRenewalRequests();
    members = FakeMemberDirectory();
    cards = FakeCardStock();
  });
  testWidgets(
    'hub opens members directly, fetches only selected section, syncs it',
    (tester) async {
      final key = GlobalKey<MemberManagementHubState>();
      final overview = AdminOverviewController(
        repository: MemberWorkspaceFixture(),
      );
      await show(
        tester,
        MemberManagementHub(
          key: key,
          overview: overview,
          capabilities: AdminCapabilities.forRole('admin'),
          onOpenDestination: (_) async {},
        ),
      );
      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(members.searches, hasLength(1));
      expect(cards.reads, isEmpty);
      expect(renewalRequests.lists, 0);
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(members.searches, hasLength(2));
      // Applications review, activation codes and invitations are deleted.
      expect(find.text('طلبات العضوية'), findsNothing);
      expect(find.text('طلبات جديدة'), findsNothing);
      expect(find.byTooltip('أدوات العضوية'), findsNothing);
      expect(find.text('إضافة عضو · رمز تفعيل'), findsNothing);
      expect(find.byKey(const Key('sell-membership')), findsOneWidget);
      await tester.tap(find.text('البطاقات'));
      await tester.pumpAndSettle();
      expect(cards.reads, hasLength(1));
      expect(find.text('JOVX-000001'), findsOneWidget);
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(cards.reads, hasLength(2));
      await tester.tap(find.text('طلبات التجديد'));
      await tester.pumpAndSettle();
      expect(find.byType(RenewalReviewScreen), findsOneWidget);
      expect(renewalRequests.lists, 1);
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(renewalRequests.lists, 2);
      await tester.pumpWidget(const SizedBox());
      overview.dispose();
    },
  );
  testWidgets('support cannot see issuing or review tools', (tester) async {
    final overview = AdminOverviewController(
          repository: MemberWorkspaceFixture(),
        );
    await show(
      tester,
      MemberManagementHub(
        overview: overview,
        capabilities: AdminCapabilities.forRole('support'),
        onOpenDestination: (_) async {},
      ),
    );
    expect(find.text('طلبات التجديد'), findsNothing);
    expect(find.byKey(const Key('sell-membership')), findsNothing);
    await tester.tap(find.text('البطاقات'));
    await tester.pumpAndSettle();
    expect(find.text('JOVX-000001'), findsOneWidget);
    expect(find.text('إضافة بطاقة بالمسح'), findsNothing);
    await tester.tap(find.text('الأعضاء'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أحمد محمد'));
    await tester.pumpAndSettle();
    expect(find.text('إيقاف بطاقة العضو'), findsNothing);
    expect(find.text('طلبات تجديد هذا العضو'), findsNothing);
    await tester.tap(find.text('العائلة'));
    await tester.pumpAndSettle();
    expect(find.text('محمد أحمد'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    overview.dispose();
  });
}
