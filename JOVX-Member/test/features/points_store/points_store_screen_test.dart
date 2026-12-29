import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_family_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_get_card_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_points_store_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_product_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_error_state.dart';
import 'package:jovx_flutter_clean/features/get_card/domain/get_card_contact.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/my_reservations_screen.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/points_store_card.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/points_store_screen.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/points_store_widgets.dart';

import 'points_store_fakes.dart';

class _StaffContact implements CardContactRepository {
  @override
  Future<String?> whatsappPhone() async => '+963944123456';
}

void main() {
  late FakePointsStoreRepository repo;

  setUp(() {
    repo = FakePointsStoreRepository()
      ..catalogue = [product(1, price: 500, place: 'فرع دمشق', months: 3), product(2, price: 90, months: 1)];
  });

  /// Returns the links the screen asked to open outside the app.
  Future<List<Uri>> mount(WidgetTester tester, GuestController controller) async {
    final opened = <Uri>[];
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(PointsStoreScreen(
      controller: controller,
      repository: repo,
      cardContact: _StaffContact(),
      openWhatsApp: (link) async {
        opened.add(link);
        return true;
      },
    )));
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('the holder sees the balance on top, then the products with a reserve button each', (tester) async {
    await mount(tester, HolderController());
    expect(find.byKey(const Key('points-store-balance')), findsOneWidget);
    expect(find.text('1,200'), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.balanceLabel), findsOneWidget);
    expect(find.byKey(const ValueKey('points-product-p1')), findsOneWidget);
    expect(find.text('مكافأة 1'), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.points(500)), findsOneWidget);
    expect(find.text('فرع دمشق'), findsNWidgets(2));
    expect(find.byKey(const Key('points-product-reserve')), findsNWidgets(2));
    expect(find.byKey(const Key('points-store-viewer-note')), findsNothing);
    expect(find.byKey(const Key('points-store-open-reservations')), findsOneWidget);
  });

  testWidgets('a product beyond the balance cannot be reserved', (tester) async {
    repo.catalogue = [product(1, price: 500), product(2, price: 4800)];
    await mount(tester, HolderController());
    FilledButton button(String id) => tester.widget(find.descendant(
          of: find.byKey(ValueKey('points-product-$id')),
          matching: find.byKey(const Key('points-product-reserve')),
        ));
    expect(button('p1').onPressed, isNotNull);
    expect(button('p2').onPressed, isNull);
  });

  testWidgets('each product shows how far the points are, and only the covered ones glow', (tester) async {
    repo.catalogue = [product(1, price: 500), product(2, price: 4800)];
    await mount(tester, HolderController());
    expect(find.text(JovxPointsStoreStrings.enoughPoints), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.remaining(3600)), findsOneWidget);
    expect(find.byKey(const ValueKey('points-progress-p1')), findsOneWidget);
    expect(find.byType(PointsStoreGlow), findsOneWidget);
    FractionallySizedBox bar(String id) => tester.widget(
      find.descendant(of: find.byKey(ValueKey('points-progress-$id')), matching: find.byType(FractionallySizedBox)),
    );
    expect(bar('p1').widthFactor, 1);
    expect(bar('p2').widthFactor, .25);
  });

  testWidgets('who cannot reserve sees no progress and no glow', (tester) async {
    await mount(tester, FamilyController());
    expect(find.text(JovxPointsStoreStrings.enoughPoints), findsNothing);
    expect(find.byType(PointsStoreGlow), findsNothing);
    expect(find.byKey(const ValueKey('points-progress-p1')), findsNothing);
  });

  testWidgets('a product with no picture shows the placeholder', (tester) async {
    await mount(tester, HolderController());
    expect(find.byKey(PointsStoreImage.placeholderKey), findsNWidgets(2));
  });

  testWidgets('a family member sees the products and his own points, with no reserve action', (tester) async {
    await mount(tester, FamilyController());
    expect(find.byKey(const ValueKey('points-product-p1')), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.balanceLabel), findsOneWidget);
    expect(find.byKey(const Key('points-store-balance-value')), findsOneWidget);
    expect(find.text(JovxFamilyStrings.pointsGoToHolder), findsOneWidget);
    expect(find.byKey(const Key('points-product-reserve')), findsNothing);
    expect(find.text(JovxPointsStoreStrings.reserve), findsNothing);
    expect(find.text(JovxPointsStoreStrings.familyViewerNote), findsOneWidget);
    expect(find.byKey(const Key('points-store-open-reservations')), findsNothing);
    expect(repo.reserveCalls, isEmpty);
  });

  testWidgets('a visitor sees the products with no balance, no gate and no reserve action', (tester) async {
    await mount(tester, GuestController());
    expect(find.byKey(const ValueKey('points-product-p1')), findsOneWidget);
    expect(find.byKey(const Key('points-store-balance')), findsNothing);
    expect(find.byKey(const Key('points-product-reserve')), findsNothing);
    expect(find.text(JovxPointsStoreStrings.visitorViewerNote), findsOneWidget);
    expect(find.byKey(const Key('points-store-open-reservations')), findsNothing);
    expect(repo.reserveCalls, isEmpty);
  });

  for (final (name, controller, family, title, body) in <(String, GuestController Function(), bool, String, String)>[
    (
      'a family member',
      FamilyController.new,
      true,
      JovxFamilyStrings.holderOnlyTitle,
      JovxGetCardStrings.familyBody,
    ),
    (
      'a visitor',
      GuestController.new,
      false,
      JovxGuestGateStrings.sheetTitle,
      JovxGetCardStrings.visitorBody('مكافأة 1'),
    ),
  ]) {
    testWidgets('$name who taps a product gets «احصل عليه», which opens WhatsApp', (tester) async {
      final opened = await mount(tester, controller());
      expect(find.text(JovxProductStrings.getIt), findsNothing);

      await tester.tap(find.text('مكافأة 1'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text(body), findsOneWidget);
      expect(find.text(JovxProductStrings.getIt), findsOneWidget);
      expect(opened, isEmpty);

      await tester.tap(find.byKey(const Key('get-card-whatsapp')));
      await tester.pumpAndSettle();
      expect(opened.single, GetCardWhatsApp.link('+963944123456', family: family));
      expect(repo.reserveCalls, isEmpty);
    });
  }

  testWidgets('the holder who taps a product gets no «احصل عليه»', (tester) async {
    final opened = await mount(tester, HolderController());
    await tester.tap(find.text('مكافأة 1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('get-card-whatsapp')), findsNothing);
    expect(find.text(JovxProductStrings.getIt), findsNothing);
    expect(find.text(JovxPointsStoreStrings.confirmTitle), findsNothing);
    expect(opened, isEmpty);
  });

  testWidgets('loading shows skeletons, then an empty message when the server lists nothing', (tester) async {
    repo.catalogue = [];
    final controller = HolderController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(PointsStoreScreen(controller: controller, repository: repo)));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byKey(const Key('points-store-empty')), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('points-store-empty')), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.emptyTitle), findsOneWidget);
  });

  testWidgets('an error shows a retry that loads again', (tester) async {
    repo.productsFailure = JovxApiException('NETWORK_ERROR');
    await mount(tester, HolderController());
    expect(find.byKey(const Key('points-store-error')), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.loadFailedTitle), findsOneWidget);
    await tester.tap(find.byKey(JovxErrorState.retryKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('points-store-error')), findsNothing);
    expect(find.byKey(const ValueKey('points-product-p1')), findsOneWidget);
  });

  testWidgets('the confirmation states the price and the pickup place, and going back reserves nothing', (tester) async {
    await mount(tester, HolderController());
    await tester.tap(find.byKey(const Key('points-product-reserve')).first);
    await tester.pumpAndSettle();
    expect(find.text(JovxPointsStoreStrings.confirmTitle), findsOneWidget);
    expect(find.textContaining('500'), findsWidgets);
    expect(
      find.text(
        '${JovxPointsStoreStrings.confirmBody('مكافأة 1', 500, 'فرع دمشق')}\n'
        '${JovxPointsStoreStrings.pickupMonths(3)}\n${JovxPointsStoreStrings.confirmNoRefund}',
      ),
      findsOneWidget,
    );
    // The owner's sentence on points is its own line of the confirmation.
    expect(find.textContaining(JovxPointsStoreStrings.confirmNoRefund), findsOneWidget);
    expect(JovxPointsStoreStrings.confirmNoRefund, 'إن لم تستلمه قبل آخر يوم، لا تعود النقاط.');
    await tester.tap(find.text(JovxPointsStoreStrings.confirmCancel));
    await tester.pumpAndSettle();
    expect(repo.reserveCalls, isEmpty);
  });

  testWidgets('a confirmed reservation shows its last day, refreshes the balance and opens حجوزاتي on request', (tester) async {
    final controller = HolderController();
    repo.mine = [reservation(1)];
    await mount(tester, controller);
    final before = controller.refreshes;
    await tester.tap(find.byKey(const Key('points-product-reserve')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(JovxPointsStoreStrings.confirmAction));
    await tester.pumpAndSettle();
    expect(repo.reserveCalls.single.productId, 'p1');
    expect(find.byKey(const Key('points-store-reserved')), findsOneWidget);
    expect(find.text(JovxPointsStoreStrings.reservedTitle), findsOneWidget);
    expect(find.textContaining('20/03/2027'), findsOneWidget);
    expect(find.textContaining(JovxPointsStoreStrings.confirmNoRefund), findsNothing, reason: 'the sentence is on the confirmation only');
    expect(find.byKey(const Key('points-store-reserved-earlier')), findsNothing);
    expect(find.text(JovxPointsStoreStrings.pickupNote), findsOneWidget);
    expect(controller.refreshes, greaterThan(before));
    expect(repo.productOffsets.length, 2, reason: 'the list was refreshed after the reservation');

    await tester.tap(find.byKey(const Key('points-store-reserved-open')));
    await tester.pumpAndSettle();
    expect(find.byType(MyReservationsScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('reservation-r1')), findsOneWidget);
  });

  testWidgets('a refusal is shown as the server decided and nothing fake succeeds', (tester) async {
    await mount(tester, HolderController());
    const messages = {
      'INSUFFICIENT_POINTS': 'رصيد نقاطك لا يكفي لهذه المكافأة.',
      'MEMBERSHIP_EXPIRED': 'انتهت عضويتك. جدّد العضوية لتتمكن من الحجز.',
      'CARD_NOT_ACTIVE': 'بطاقتك موقوفة. لا يمكن الحجز الآن.',
      'REWARD_OUT_OF_STOCK': 'نفدت كمية هذه المكافأة.',
    };
    for (final entry in messages.entries) {
      repo.reserveFailure = JovxApiException(entry.key, status: 409);
      await tester.tap(find.byKey(const Key('points-product-reserve')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(JovxPointsStoreStrings.confirmAction));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget, reason: entry.key);
      expect(find.byKey(const Key('points-store-reserved')), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a double tap on the confirm sends one request', (tester) async {
    await mount(tester, HolderController());
    repo.reserveGate = Completer<void>();
    await tester.tap(find.byKey(const Key('points-product-reserve')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(JovxPointsStoreStrings.confirmAction));
    await tester.pump();
    // While the request runs no button starts another one.
    for (final button in tester.widgetList<FilledButton>(find.byKey(const Key('points-product-reserve')))) {
      expect(button.onPressed, isNull);
    }
    repo.reserveGate!.complete();
    await tester.pumpAndSettle();
    expect(repo.reserveCalls, hasLength(1));
  });
}
