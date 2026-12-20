import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_providers.dart';

import 'points_store_fakes.dart';

/// Nothing in the hub of this test reads the legacy repository.
class _NoLegacy implements AdminRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('legacy repository used: ${invocation.memberName}');
}

Future<void> pumpHub(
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
            body: AdminFocusScope(
              focus: AdminFocus.pointsStore,
              child: CommerceHubScreen(
                repository: _NoLegacy(),
                capabilities: capabilities,
                onOpenDestination: (_) async {},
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
  testWidgets('the points store focus lands on the new tab', (tester) async {
    final store = FakePointsStore(products: [sampleProduct('a', name: 'سماعة')]);
    await pumpHub(tester, AdminCapabilities.forRole('super_admin'), store);
    expect(find.text('سماعة'), findsOneWidget);
    expect(find.byKey(const Key('points-store-section-handover')), findsOneWidget);
    expect(store.calls, ['products 0']);
  });

  testWidgets('an admin with only the hand-over permission sees only it', (tester) async {
    final store = FakePointsStore();
    await pumpHub(
      tester,
      AdminCapabilities.forRole('admin', authorities: {'rewards.handover'}),
      store,
    );
    expect(find.byKey(const Key('reward-handover-scan')), findsOneWidget);
    expect(find.byKey(const Key('points-store-section-products')), findsNothing);
    expect(store.calls, isEmpty);
  });
}
