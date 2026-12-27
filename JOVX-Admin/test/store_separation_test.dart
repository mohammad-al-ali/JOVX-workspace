import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/access/admin_feature_visibility.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/dashboard_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_work_controller.dart';
import 'package:jovx_admin_flutter/features/product_review/product_review_providers.dart';
import 'package:jovx_admin_flutter/features/store/jovx_product_editor_screen.dart';
import 'package:jovx_admin_flutter/features/support/support_providers.dart';

import 'features/support/support_fakes.dart';
import 'support/fake_product_review.dart';
import 'admin_commerce_phase3_test.dart';

class SeparateStoreFixture extends CommerceWorkspaceFixture {
  final reads = <String>[];
  @override
  Future<Map<String, dynamic>> store({String section = 'all'}) async {
    reads.add('catalog:$section');
    final data = await super.store(section: section);
    return {
      ...data,
      'products': products
          .where(
            (p) =>
                section == 'all' ||
                ((p['specs'] as Map?)?['reward_only'] == true) ==
                    (section == 'points'),
          )
          .toList(),
    };
  }

  @override
  Future<Map<String, dynamic>> inventory({String section = 'all'}) async {
    reads.add('inventory:$section');
    return store(section: section);
  }

  @override
  Future<Map<String, dynamic>> orders({String section = 'all'}) async {
    reads.add('orders:$section');
    return {
      'orders': [
        {'id': '$section-new', 'status': 'confirmed'},
      ],
      'has_more': true,
    };
  }

  @override
  Future<Map<String, dynamic>> olderOrders(
    int offset, {
    String section = 'all',
  }) async {
    reads.add('older:$section:$offset');
    return {
      'orders': [
        {'id': '$section-old', 'status': 'completed'},
      ],
      'has_more': false,
    };
  }
}

void main() {
  test('the general store queue pages its own orders', () async {
    final repo = SeparateStoreFixture();
    final work = HomeWorkController(repo, support: FakeAdminSupportRepository.new);
    await work.refresh(HomeWorkSection.generalStore);
    await work.loadOlderStoreOrders(HomeWorkSection.generalStore);
    expect(repo.reads, ['orders:general', 'older:general:1']);
    expect(
      (work.snapshots[HomeWorkSection.generalStore]!['orders'] as List).map(
        (r) => r['id'],
      ),
      ['general-new', 'general-old'],
    );
    work.dispose();
  });
  testWidgets('SH3 catalog, create action and inventory stay general-store only', (
    tester,
  ) async {
    // The points store tab is the new Spring screen (see
    // features/points_store); only the general store keeps this old catalog.
    final repo = SeparateStoreFixture();
    await showWorkspace(
      tester,
      AdminFocusScope(
        focus: AdminFocus.commerce,
        child: CommerceHubScreen(
          repository: repo,
          capabilities: AdminCapabilities.forRole('super_admin'),
          onOpenDestination: (_) async {},
        ),
      ),
    );
    expect(repo.reads, ['catalog:general']);
    expect(find.text('قهوة عربية'), findsOneWidget);
    expect(find.text('إبريق شاي'), findsNothing);
    expect(find.text('إضافة منتج بالنقاط'), findsNothing);
    // Review moved to its own screen; the legacy store screen has no tab for it.
    expect(find.text('مراجعة منتجات الشركاء'), findsNothing);
    await tester.tap(find.text('إضافة منتج للمتجر العام'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<JovxProductEditorScreen>(find.byType(JovxProductEditorScreen))
          .initialRewardOnly,
      isFalse,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('المخزون'));
    await tester.pumpAndSettle();
    expect(repo.reads, contains('inventory:general'));
    // The points store chip is still offered; the new screen behind it is
    // covered by features/points_store/points_store_hub_test.dart.
    final other = find.widgetWithText(ChoiceChip, 'متجر النقاط');
    await tester.ensureVisible(other);
    expect(other, findsOneWidget);
  }, skip: !AdminFeatureVisibility.generalStore);
  testWidgets('SH3 starts on partners while the general store is hidden', (
    tester,
  ) async {
    final repo = SeparateStoreFixture();
    await showWorkspace(
      tester,
      AdminFocusScope(
        focus: AdminFocus.commerce,
        child: CommerceHubScreen(
          repository: repo,
          capabilities: AdminCapabilities.forRole('super_admin'),
          onOpenDestination: (_) async {},
        ),
      ),
    );
    expect(repo.calls, ['partners:::1']);
    expect(repo.reads, isEmpty);
    expect(find.widgetWithText(ChoiceChip, 'المتجر العام'), findsNothing);
  }, skip: AdminFeatureVisibility.generalStore);
  testWidgets('focused home remains usable at 320px with large Arabic text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final focus in [AdminFocus.pointsStore, AdminFocus.commerce]) {
      await tester.pumpWidget(
        ProviderScope(overrides: [
          productReviewRepositoryProvider.overrideWithValue(FakeProductReview()),
          adminSupportRepositoryProvider.overrideWithValue(
            FakeAdminSupportRepository(tickets: [supportSummary()]),
          ),
        ], child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 900),
              textScaler: TextScaler.linear(1.6),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: DashboardScreen(
                  repository: SeparateStoreFixture(),
                  capabilities: AdminCapabilities.forRole('super_admin'),
                  focus: focus,
                  active: false,
                  onOpenDestination: (_) async {},
                ),
              ),
            ),
          ),
        )),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
  testWidgets('staff shortcut retains its store scope', (tester) async {
    for (final focus in [AdminFocus.pointsStore, AdminFocus.commerce]) {
      final opened = <AdminRouteIntent>[];
      await showWorkspace(
        tester,
        DashboardScreen(
          repository: SeparateStoreFixture(),
          capabilities: AdminCapabilities.forRole('super_admin'),
          focus: focus,
          active: false,
          onOpenDestination: (v) async {
            opened.add(v);
          },
        ),
      );
      // While the general store is hidden, SH3 keeps only the partners and
      // product review shortcuts.
      if (focus == AdminFocus.commerce && !AdminFeatureVisibility.generalStore) {
        for (final gone in [
          'طلبات المتجر العام',
          'منتجات المتجر العام',
          'المخزون',
        ]) {
          expect(find.widgetWithText(OutlinedButton, gone), findsNothing);
        }
      }
      final (label, destination) = focus == AdminFocus.pointsStore
          ? ('متجر النقاط', AdminDestinationId.commerceHub)
          : AdminFeatureVisibility.generalStore
          ? ('منتجات المتجر العام', AdminDestinationId.storeProducts)
          : ('مراجعة منتجات الشركاء', AdminDestinationId.storeReview);
      await tester.tap(find.widgetWithText(OutlinedButton, label));
      expect(opened.single.destination, destination);
      expect(
        opened.single.payload['store_section'],
        focus == AdminFocus.pointsStore ? isNull : 'general',
      );
      expect(AdminFocus.commerce.highlightsCommerce(1), isFalse);
      expect(AdminFocus.commerce.highlightsCommerce(3), isTrue);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
