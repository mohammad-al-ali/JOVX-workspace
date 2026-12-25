import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/points/domain/points_models.dart';
import 'package:jovx_flutter_clean/features/points/data/points_repository.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_balance_header.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';
import 'package:jovx_flutter_clean/features/points_banner/presentation/points_banner_slot.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/points_store_screen.dart';

import '../points_store/points_store_fakes.dart';
import 'points_banner_fakes.dart';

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
  Future<void> size(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> points(
    WidgetTester tester,
    GuestController c,
    FakePointsBannerRepository banner,
  ) async {
    await size(tester);
    addTearDown(c.dispose);
    await tester.pumpWidget(
      app(
        PointsScreen(
          controller: c,
          repository: _Points(),
          bannerRepository: banner,
          cardContact: FakeCardContact('963944000111'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> store(
    WidgetTester tester,
    GuestController c,
    FakePointsBannerRepository banner,
  ) async {
    await size(tester);
    addTearDown(c.dispose);
    final repo = FakePointsStoreRepository()..catalogue = [product(1)];
    await tester.pumpWidget(
      app(
        PointsStoreScreen(
          controller: c,
          repository: repo,
          bannerRepository: banner,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('points page: the banner sits right below the balance header', (
    tester,
  ) async {
    final banner = FakePointsBannerRepository(banner: sampleBanner);
    await points(tester, HolderController(), banner);
    final header = tester.getRect(find.byType(PointsBalanceHeader));
    final box = tester.getRect(find.byKey(PointsBannerSlot.bannerKey));
    expect(box.top, greaterThanOrEqualTo(header.bottom));
    expect(box.top - header.bottom, lessThan(40));
    expect(find.byKey(PointsBannerSlot.buttonKey), findsNothing);
    expect(banner.loads, 1);
  });

  testWidgets('points page: the family member gets the button', (tester) async {
    await points(
      tester,
      FamilyController(),
      FakePointsBannerRepository(banner: sampleBanner),
    );
    expect(find.byKey(PointsBannerSlot.buttonKey), findsOneWidget);
  });

  testWidgets('points page: hidden banner leaves no box and no button', (
    tester,
  ) async {
    await points(tester, FamilyController(), FakePointsBannerRepository());
    expect(find.byKey(PointsBannerSlot.bannerKey), findsNothing);
    expect(find.byKey(PointsBannerSlot.buttonKey), findsNothing);
  });

  testWidgets('points page: a refresh removes a banner that was hidden', (
    tester,
  ) async {
    final banner = FakePointsBannerRepository(banner: sampleBanner);
    await points(tester, HolderController(), banner);
    banner.banner = null;
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(banner.loads, 2);
    expect(find.byKey(PointsBannerSlot.bannerKey), findsNothing);
  });

  testWidgets('store page: a refresh removes a banner that was hidden', (
    tester,
  ) async {
    final banner = FakePointsBannerRepository(banner: sampleBanner);
    await store(tester, HolderController(), banner);
    banner.banner = null;
    final refreshed = tester
        .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
        .show();
    await tester.pumpAndSettle();
    await refreshed;
    expect(banner.loads, 2);
    expect(find.byKey(PointsBannerSlot.bannerKey), findsNothing);
  });

  testWidgets('points page: a visitor never asks for the banner', (
    tester,
  ) async {
    final banner = FakePointsBannerRepository(banner: sampleBanner);
    await points(tester, GuestController(), banner);
    expect(banner.loads, 0);
  });

  testWidgets('store page: the banner sits right below the balance card', (
    tester,
  ) async {
    final banner = FakePointsBannerRepository(banner: sampleBanner);
    await store(tester, HolderController(), banner);
    final card = tester.getRect(find.byKey(const Key('points-store-balance')));
    final box = tester.getRect(find.byKey(PointsBannerSlot.bannerKey));
    expect(box.top, greaterThanOrEqualTo(card.bottom));
    expect(box.top - card.bottom, lessThan(40));
    expect(find.byKey(PointsBannerSlot.buttonKey), findsNothing);
  });

  testWidgets(
    'store page: the family member gets the button; a visitor gets nothing',
    (tester) async {
      await store(
        tester,
        FamilyController(),
        FakePointsBannerRepository(banner: sampleBanner),
      );
      expect(find.byKey(PointsBannerSlot.buttonKey), findsOneWidget);
    },
  );

  testWidgets('store page: a visitor never asks for the banner', (
    tester,
  ) async {
    final banner = FakePointsBannerRepository(banner: sampleBanner);
    await store(tester, GuestController(), banner);
    expect(banner.loads, 0);
    expect(find.byKey(PointsBannerSlot.bannerKey), findsNothing);
  });
}
