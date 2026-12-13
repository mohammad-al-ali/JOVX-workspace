import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/dashboard_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_work_controller.dart';
import 'package:jovx_admin_flutter/features/store/jovx_product_editor_screen.dart';

import 'features/support/support_fakes.dart';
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
  test('home queues keep separate snapshots and pagination', () async {
    final repo = SeparateStoreFixture();
    final work = HomeWorkController(repo, support: FakeAdminSupportRepository.new);
    await work.refresh(HomeWorkSection.store);
    await work.refresh(HomeWorkSection.generalStore);
    await work.loadOlderStoreOrders(HomeWorkSection.generalStore);
    expect(repo.reads, ['orders:points', 'orders:general', 'older:general:1']);
    expect(
      (work.snapshots[HomeWorkSection.store]!['orders'] as List).length,
      1,
    );
    expect(
      (work.snapshots[HomeWorkSection.generalStore]!['orders'] as List).map(
        (r) => r['id'],
      ),
      ['general-new', 'general-old'],
    );
    work.dispose();
  });
  testWidgets('MN2 and SH3 catalog, create action and inventory stay separate', (
    tester,
  ) async {
    for (final focus in [AdminFocus.pointsStore, AdminFocus.commerce]) {
      final repo = SeparateStoreFixture();
      final points = focus == AdminFocus.pointsStore;
      await showWorkspace(
        tester,
        AdminFocusScope(
          focus: focus,
          child: CommerceHubScreen(
            repository: repo,
            capabilities: AdminCapabilities.forRole('super_admin'),
            onOpenDestination: (_) async {},
          ),
        ),
      );
      expect(repo.reads, ['catalog:${points ? 'points' : 'general'}']);
      expect(find.text(points ? 'إبريق شاي' : 'قهوة عربية'), findsOneWidget);
      expect(find.text(points ? 'قهوة عربية' : 'إبريق شاي'), findsNothing);
      expect(
        find.text(points ? 'إضافة منتج للمتجر العام' : 'إضافة منتج بالنقاط'),
        findsNothing,
      );
      expect(
        find.text('مراجعة منتجات الشركاء'),
        points ? findsNothing : findsOneWidget,
      );
      await tester.tap(
        find.text(points ? 'إضافة منتج بالنقاط' : 'إضافة منتج للمتجر العام'),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<JovxProductEditorScreen>(
              find.byType(JovxProductEditorScreen),
            )
            .initialRewardOnly,
        points,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('المخزون'));
      await tester.pumpAndSettle();
      expect(
        repo.reads,
        contains('inventory:${points ? 'points' : 'general'}'),
      );
      // Full privileges: both accounts can still deliberately open the other store.
      final other = find.widgetWithText(
        ChoiceChip,
        points ? 'المتجر العام' : 'متجر النقاط',
      );
      await tester.ensureVisible(other);
      await tester.tap(other);
      await tester.pumpAndSettle();
      expect(repo.reads.last, 'catalog:${points ? 'general' : 'points'}');
      await tester.pumpWidget(const SizedBox());
    }
  });
  testWidgets('focused home remains usable at 320px with large Arabic text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final focus in [AdminFocus.pointsStore, AdminFocus.commerce]) {
      await tester.pumpWidget(
        MaterialApp(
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
        ),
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
      await tester.tap(
        find.widgetWithText(
          OutlinedButton,
          focus == AdminFocus.pointsStore
              ? 'طلبات النقاط'
              : 'طلبات المتجر العام',
        ),
      );
      expect(opened.single.destination, AdminDestinationId.storeOrders);
      expect(
        opened.single.payload['store_section'],
        focus == AdminFocus.pointsStore ? 'points' : 'general',
      );
      expect(AdminFocus.commerce.highlightsCommerce(1), isFalse);
      expect(AdminFocus.commerce.highlightsCommerce(3), isTrue);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
