import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_points_store_strings.dart';
import 'package:jovx_flutter_clean/features/points/data/points_repository.dart';
import 'package:jovx_flutter_clean/features/points/domain/points_models.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';
import 'package:jovx_flutter_clean/features/points_store/data/api_points_store_repository.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/my_reservations_screen.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/points_store_screen.dart';

import 'points_store_fakes.dart';

class _Points extends PointsRepository {
  final snapshot = PointsSnapshot.fromJson({
    'balance': 79,
    'balance_value_syp': 0,
    'available_balance': 79,
    'membership_active': true,
    'wallet_status': 'active',
    'membership_kind': 'primary',
    'wallet_shared': false,
    'rule': {'syp_per_point': 10000, 'redemption_syp_per_point': 100},
    'summary': {'earned_total': 79, 'spent_total': 0, 'entries': 0},
    'rows': [],
  });

  @override
  Future<PointsSnapshot> load() async => snapshot;

}

void main() {
  late FakePointsStoreRepository fake;
  late PointsStoreRepositoryFactoryRestore restore;

  setUp(() {
    fake = FakePointsStoreRepository()..catalogue = [product(1)];
    restore = PointsStoreRepositoryFactoryRestore();
    pointsStoreRepositoryFactory = () => fake;
  });
  tearDown(() => restore.undo());

  Future<void> mount(WidgetTester tester, GuestController controller) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(PointsScreen(controller: controller, repository: _Points())));
    await tester.pumpAndSettle();
  }

  testWidgets('the points page of the card holder links to the points store and to حجوزاتي', (tester) async {
    await mount(tester, HolderController());
    await tester.tap(find.byKey(const Key('points-open-store')));
    await tester.pumpAndSettle();
    expect(find.byType(PointsStoreScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('points-product-p1')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('points-open-reservations')));
    await tester.tap(find.byKey(const Key('points-open-reservations')));
    await tester.pumpAndSettle();
    expect(find.byType(MyReservationsScreen), findsOneWidget);
  });

  testWidgets('the page is named for the points, and the store only once, on its row', (tester) async {
    await mount(tester, HolderController());
    expect(find.text(JovxPointsStoreStrings.pointsPageTitle), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.title), findsOneWidget);
  });

  testWidgets('a family member can open the points store but has no حجوزاتي', (tester) async {
    await mount(tester, FamilyController());
    expect(find.byKey(const Key('points-open-store')), findsOneWidget);
    expect(find.byKey(const Key('points-open-reservations')), findsNothing);
  });
}

/// Puts the real repository factory back after a test that replaced it.
class PointsStoreRepositoryFactoryRestore {
  final _original = pointsStoreRepositoryFactory;
  void undo() => pointsStoreRepositoryFactory = _original;
}
