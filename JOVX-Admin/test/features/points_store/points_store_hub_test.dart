import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_providers.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_screen.dart';

import 'points_store_fakes.dart';

/// The points store tab, offering what the capabilities allow.
Future<void> pumpTab(
  WidgetTester tester,
  AdminCapabilities capabilities,
  FakePointsStore store,
) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [pointsStoreRepositoryProvider.overrideWithValue(store)],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: PointsStoreScreen(
              canManage: capabilities.allows(AdminCapability.pointsStoreManage),
              canHandover: capabilities.allows(
                AdminCapability.pointsStoreHandover,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the tab opens on the products, with the hand-over beside', (
    tester,
  ) async {
    final store = FakePointsStore(products: [sampleProduct('a', name: 'سماعة')]);
    await pumpTab(tester, AdminCapabilities.forRole('super_admin'), store);
    expect(find.text('سماعة'), findsOneWidget);
    expect(find.byKey(const Key('points-store-section-handover')), findsOneWidget);
    expect(store.calls, ['products 0']);
  });

  testWidgets('an admin with only the hand-over permission sees only it', (
    tester,
  ) async {
    final store = FakePointsStore();
    await pumpTab(
      tester,
      AdminCapabilities.forRole('admin', authorities: {'rewards.handover'}),
      store,
    );
    expect(find.byKey(const Key('reward-handover-scan')), findsOneWidget);
    expect(find.byKey(const Key('points-store-section-products')), findsNothing);
    expect(store.calls, isEmpty);
  });
}
