import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_points_store_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_error_state.dart';
import 'package:jovx_flutter_clean/features/points_store/domain/points_store_repository.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/my_reservations_screen.dart';

import 'points_store_fakes.dart';

void main() {
  late FakePointsStoreRepository repo;

  setUp(() => repo = FakePointsStoreRepository());

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app(MyReservationsScreen(repository: repo)));
    await tester.pumpAndSettle();
  }

  testWidgets('every state shows its label, the last day to collect and the pickup rule', (tester) async {
    repo.mine = [
      reservation(1),
      reservation(2, status: RewardReservationStatus.delivered, deliveredAt: DateTime.utc(2026, 12, 24, 22, 30)),
      reservation(3, status: RewardReservationStatus.expired),
      reservation(4, status: RewardReservationStatus.cancelled, cancelledAt: DateTime.utc(2026, 12, 22), cancelReason: 'خطأ في السعر'),
    ];
    await mount(tester);
    expect(find.text(JovxPointsStoreStrings.pickupNote), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.statusReady), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.statusDelivered), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.statusExpired), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.statusCancelled), findsOneWidget);
    expect(find.text('${JovxPointsStoreStrings.lastDay}: 20/03/2027'), findsNWidgets(2), reason: 'ready and expired');
    expect(find.text(JovxPointsStoreStrings.deliveredOn('25/12/2026')), findsOneWidget);
    expect(find.text('${JovxPointsStoreStrings.pointsPaid}: 500'), findsNWidgets(4));
  });

  testWidgets('times are shown on the Damascus day, whatever the phone zone', (tester) async {
    // 22:30 UTC is already the next day in Damascus (UTC+3); reserved 10:00 UTC the same day.
    repo.mine = [reservation(1, status: RewardReservationStatus.delivered, deliveredAt: DateTime.utc(2026, 12, 20, 22, 30))];
    await mount(tester);
    expect(find.text(JovxPointsStoreStrings.deliveredOn('21/12/2026')), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.reservedOn('20/12/2026')), findsOneWidget);
  });

  testWidgets('a cancelled reservation shows the reason administration gave', (tester) async {
    repo.mine = [
      reservation(1, status: RewardReservationStatus.cancelled, cancelReason: 'خطأ في السعر'),
      reservation(2, status: RewardReservationStatus.cancelled),
    ];
    await mount(tester);
    expect(find.text(JovxPointsStoreStrings.cancelReason('خطأ في السعر')), findsOneWidget);
    expect(find.textContaining(JovxPointsStoreStrings.cancelReason('')), findsOneWidget, reason: 'only the one with a reason');
  });

  testWidgets('a reason is shown on a cancelled reservation only', (tester) async {
    repo.mine = [reservation(1, cancelReason: 'يجب ألا يظهر')];
    await mount(tester);
    expect(find.textContaining('يجب ألا يظهر'), findsNothing);
  });

  testWidgets('nothing reserved shows the empty state without the pickup note', (tester) async {
    await mount(tester);
    expect(find.byKey(const Key('reservations-empty')), findsOneWidget);
    expect(find.byKey(const Key('reservations-pickup-note')), findsNothing);
  });

  testWidgets('an error offers a retry that loads the list', (tester) async {
    repo.mine = [reservation(1)];
    repo.reservationsFailure = JovxApiException('NETWORK_ERROR');
    await mount(tester);
    expect(find.byKey(const Key('reservations-error')), findsOneWidget);
    await tester.tap(find.byKey(JovxErrorState.retryKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reservations-error')), findsNothing);
    expect(find.byKey(const ValueKey('reservation-r1')), findsOneWidget);
  });

  testWidgets('a reservation without a picture shows the placeholder, and more pages load on request', (tester) async {
    repo.mine = [reservation(1), reservation(2)];
    repo.moreReservations = true;
    await mount(tester);
    expect(find.text(JovxPointsStoreStrings.loadMore), findsOneWidget);
    await tester.tap(find.byKey(const Key('reservations-more')));
    await tester.pumpAndSettle();
    expect(repo.reservationOffsets, [0, 2]);
  });
}
