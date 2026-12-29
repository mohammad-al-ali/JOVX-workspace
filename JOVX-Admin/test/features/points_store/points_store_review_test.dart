import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/points_store/domain/points_store.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/handover_controller.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_providers.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_screen.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/product_editor_screen.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/products_controller.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/reservations_controller.dart';

import 'points_store_fakes.dart';

const _draft = RewardProductDraft(
  name: 'سماعة جديدة',
  pointsPrice: 120,
  stock: 9,
  pickupPlace: 'الفرع',
  pickupMonths: 3,
);

Future<void> pump(
  WidgetTester tester,
  FakePointsStore repository, {
  String? scanned,
  bool manage = true,
}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [pointsStoreRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: PointsStoreScreen(
              canManage: manage,
              canHandover: true,
              pickImage: () async => null,
              readCode: (_) async => scanned,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// A new product is opened from the shell's «+»: the editor on its own.
Future<void> openEditor(WidgetTester tester, FakePointsStore repository) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ProductEditorScreen(repository: repository),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Picks a status from the sheet behind the sliders button.
Future<void> statusFilter(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const Key('search-filter')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('reward-filter-$name')));
  await tester.pumpAndSettle();
}

Future<void> section(WidgetTester tester, String name) async {
  final chip = find.byKey(Key('points-store-section-$name'));
  await tester.ensureVisible(chip);
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  group('hand-over', () {
    test('a refused re-scan drops the previous member', () async {
      final repository = FakePointsStore()..nextScan = scanOf([pickup('r1', 'سماعة')]);
      final controller = HandoverController(repository);
      await controller.readCode('JX2.a');
      await controller.deliver('r1');
      expect(controller.deliveredIds, {'r1'});
      repository.refuse = PointsStoreFailure.familyCodeNotAllowed;
      await controller.readCode('JX3.fam');
      expect(controller.scan, isNull);
      expect(controller.deliveredIds, isEmpty);
      expect(controller.failure, PointsStoreFailure.familyCodeNotAllowed);
    });

    testWidgets('the screen shows the refusal, not the earlier member', (tester) async {
      final repository = FakePointsStore()..nextScan = scanOf([pickup('r1', 'سماعة')]);
      await pump(tester, repository, scanned: 'JX2.a');
      await section(tester, 'handover');
      await tester.tap(find.byKey(const Key('reward-handover-scan')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reward-deliver-r1')), findsOneWidget);
      repository.refuse = PointsStoreFailure.familyCodeNotAllowed;
      await tester.tap(find.byKey(const Key('reward-handover-scan')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reward-deliver-r1')), findsNothing);
      expect(find.byKey(const Key('reward-handover-member')), findsNothing);
      expect(find.byKey(const Key('reward-handover-error')), findsOneWidget);
    });

    test('a late refusal of scan 1 never wipes scan 2', () async {
      final repository = FakePointsStore()
        ..scans.addAll([
          scanOf([pickup('r1', 'سماعة')], id: 'scan-1'),
          scanOf([pickup('r2', 'قبعة')], id: 'scan-2'),
        ]);
      final controller = HandoverController(repository);
      await controller.readCode('JX2.a');
      repository.holdDeliver = Completer<void>();
      final late = controller.deliver('r1');
      await Future<void>.delayed(Duration.zero);
      await controller.readCode('JX2.b');
      expect(controller.scan!.id, 'scan-2');
      repository.refuse = PointsStoreFailure.scanExpired;
      repository.holdDeliver!.complete();
      expect(await late, PointsStoreFailure.scanExpired);
      expect(controller.scan!.id, 'scan-2');
      expect(controller.failure, isNull);
      expect(controller.deliveredIds, isEmpty);
    });

    test('a second tap on a reservation being delivered is ignored', () async {
      final repository = FakePointsStore()..nextScan = scanOf([pickup('r1', 'سماعة')]);
      final controller = HandoverController(repository);
      await controller.readCode('JX2.a');
      repository.holdDeliver = Completer<void>();
      final first = controller.deliver('r1');
      await Future<void>.delayed(Duration.zero);
      expect(await controller.deliver('r1'), PointsStoreFailure.ignored);
      repository.holdDeliver!.complete();
      expect(await first, isNull);
      expect(repository.calls.where((c) => c.startsWith('deliver')), hasLength(1));
    });
  });

  group('lists', () {
    test('a slow answer for an old filter never wins', () async {
      final repository = FakePointsStore(
        reservations: [
          sampleReservation('r1'),
          sampleReservation('r2', status: ReservationStatus.delivered),
        ],
      );
      final slow = Completer<void>();
      repository.onReservations = (status, offset) async {
        if (status == ReservationStatus.ready) await slow.future;
      };
      final controller = ReservationsController(repository);
      final first = controller.setFilter(ReservationStatus.ready);
      await controller.setFilter(ReservationStatus.delivered);
      slow.complete();
      await first;
      expect(controller.items.map((r) => r.id), ['r2']);
      expect(controller.loading, isFalse);
    });

    test('a next page finishing after a filter change is dropped', () async {
      final repository = FakePointsStore(
        reservations: [for (var i = 0; i < 5; i++) sampleReservation('r$i')],
      );
      final controller = ReservationsController(repository);
      await controller.load();
      final gate = Completer<void>();
      repository.onReservations = (status, offset) async {
        if (offset > 0) await gate.future;
      };
      final more = controller.loadMore();
      await Future<void>.delayed(Duration.zero);
      repository.onReservations = null;
      await controller.setFilter(ReservationStatus.delivered);
      gate.complete();
      await more;
      expect(controller.items, isEmpty);
      expect(controller.loadingMore, isFalse);
    });

    test('a failed read under a new filter shows no old rows and keeps the reason', () async {
      final repository = FakePointsStore(reservations: [sampleReservation('r1')]);
      final controller = ReservationsController(repository);
      await controller.load();
      expect(controller.items, hasLength(1));
      repository.refuseListing = PointsStoreFailure.forbidden;
      await controller.setFilter(ReservationStatus.expired);
      expect(controller.items, isEmpty);
      expect(controller.failed, isTrue);
      expect(controller.failure, PointsStoreFailure.forbidden);
    });

    testWidgets('a forbidden read says there is no permission', (tester) async {
      final repository = FakePointsStore()..refuseListing = PointsStoreFailure.forbidden;
      await pump(tester, repository);
      expect(find.text('لا تملك صلاحية لعرض هذه القائمة.'), findsOneWidget);
      expect(find.textContaining('الاتصال'), findsNothing);
    });

    testWidgets('a failed refresh keeps the rows and shows a banner with retry', (tester) async {
      final repository = FakePointsStore(products: [sampleProduct('a')]);
      await pump(tester, repository);
      expect(find.byKey(const Key('points-store-banner')), findsNothing);
      repository.refuseListing = PointsStoreFailure.network;
      await tester.fling(find.byKey(const Key('reward-products-list')), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('points-store-banner')), findsOneWidget);
      expect(find.byKey(const Key('reward-product-a')), findsOneWidget);
      repository.refuseListing = null;
      await tester.tap(find.byKey(const Key('points-store-banner-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('points-store-banner')), findsNothing);
    });

    testWidgets('the log clears the old rows when its filter changes and fails', (tester) async {
      final repository = FakePointsStore(reservations: [sampleReservation('r1')]);
      await pump(tester, repository);
      await section(tester, 'reservations');
      await statusFilter(tester, 'all');
      expect(find.byKey(const Key('reward-reservation-r1')), findsOneWidget);
      repository.refuseListing = PointsStoreFailure.network;
      await statusFilter(tester, 'expired');
      expect(find.byKey(const Key('reward-reservation-r1')), findsNothing);
      expect(find.byKey(const Key('points-store-retry')), findsOneWidget);
    });
  });

  group('editor', () {
    test('a retried creation keeps its request id, and a new editor gets a new one', () async {
      final repository = FakePointsStore()..loseNextCreateAnswer = true;
      final editor = ProductEditorController(repository);
      final lost = await editor.save(_draft, published: true);
      expect(lost.failure, PointsStoreFailure.network);
      final retry = await editor.save(_draft, published: true);
      expect(retry.ok, isTrue);
      expect(repository.requestIds.toSet(), hasLength(1));
      expect(repository.products_, hasLength(1));
      await ProductEditorController(repository).save(_draft, published: true);
      expect(repository.requestIds.toSet(), hasLength(2));
    });

    test('a retried creation brings the saved product to the edited draft', () async {
      final repository = FakePointsStore()..loseNextCreateAnswer = true;
      final editor = ProductEditorController(repository);
      await editor.save(_draft, published: true);
      const edited = RewardProductDraft(
        name: 'سماعة معدلة',
        pointsPrice: 150,
        stock: 4,
        pickupPlace: 'الفرع',
        pickupMonths: 3,
      );
      final result = await editor.save(edited, published: false);
      expect(result.ok, isTrue);
      expect(result.product!.name, 'سماعة معدلة');
      expect(result.product!.stock, 4);
      expect(result.product!.published, isFalse);
      // The follow-up edit expects the stock the server returned (9).
      expect(repository.calls, contains('update new-0 4 expected 9'));
      expect(repository.calls.last, 'published new-0 false');
    });

    test('a retried creation with an unchanged draft needs no follow-up', () async {
      final repository = FakePointsStore()..loseNextCreateAnswer = true;
      final editor = ProductEditorController(repository);
      await editor.save(_draft, published: true);
      await editor.save(_draft, published: true);
      expect(repository.calls.where((c) => c.startsWith('update')), isEmpty);
    });

    test('a failed stock reload is reported and nothing is claimed', () async {
      final repository = FakePointsStore(products: [sampleProduct('a', stock: 5)])
        ..serverStock = 3
        ..refuseReload = PointsStoreFailure.network;
      final editor = ProductEditorController(repository, product: sampleProduct('a', stock: 5));
      final result = await editor.save(_draft, published: true);
      expect(result.failure, PointsStoreFailure.stockChanged);
      expect(result.stockReloaded, isFalse);
      expect(editor.expectedStock, 5);
    });

    test('a second save while one runs is ignored', () async {
      final repository = FakePointsStore();
      repository.holdCreate = Completer<void>();
      final editor = ProductEditorController(repository);
      final first = editor.save(_draft, published: true);
      await Future<void>.delayed(Duration.zero);
      final second = await editor.save(_draft, published: true);
      expect(second.failure, PointsStoreFailure.ignored);
      repository.holdCreate!.complete();
      expect((await first).ok, isTrue);
      expect(repository.requestIds, hasLength(1));
    });

    testWidgets('out-of-range numbers are refused before anything is sent', (tester) async {
      final repository = FakePointsStore();
      await openEditor(tester, repository);
      await tester.enterText(find.byKey(const Key('reward-editor-name')), 'سماعة');
      await tester.enterText(find.byKey(const Key('reward-editor-price')), '0');
      await tester.enterText(find.byKey(const Key('reward-editor-stock')), '1000001');
      await tester.enterText(find.byKey(const Key('reward-editor-place')), 'الفرع');
      await tester.enterText(find.byKey(const Key('reward-editor-months')), '61');
      await tester.tap(find.byKey(const Key('reward-editor-save')));
      await tester.pumpAndSettle();
      expect(find.text('السعر من 1 إلى 1000000000 نقطة.'), findsOneWidget);
      expect(find.text('المخزون من 0 إلى 1000000.'), findsOneWidget);
      expect(find.text('المدة من 1 إلى 60 شهراً.'), findsOneWidget);
      expect(repository.calls.where((c) => c.startsWith('create')), isEmpty);
    });

    testWidgets('a failed reload keeps the typed stock and says so', (tester) async {
      final repository = FakePointsStore(products: [sampleProduct('a', stock: 5)])
        ..serverStock = 3
        ..refuseReload = PointsStoreFailure.network;
      await pump(tester, repository);
      await tester.tap(find.byKey(const Key('reward-product-a')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reward-editor-stock')), '9');
      await tester.tap(find.byKey(const Key('reward-editor-save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('تعذر تحميل الرقم'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(find.byKey(const Key('reward-editor-stock'))).controller!.text,
        '9',
      );
    });
  });

  group('double taps', () {
    test('publishing twice at once sends one request', () async {
      final repository = FakePointsStore(products: [sampleProduct('a')]);
      final controller = ProductsController(repository);
      await controller.load();
      repository.holdPublish = Completer<void>();
      final first = controller.setPublished(controller.items.single, false);
      expect(await controller.setPublished(controller.items.single, false), PointsStoreFailure.ignored);
      repository.holdPublish!.complete();
      expect(await first, isNull);
      expect(repository.calls.where((c) => c.startsWith('published')), hasLength(1));
    });

    test('cancelling twice at once sends one request', () async {
      final repository = FakePointsStore(reservations: [sampleReservation('r1')]);
      final controller = ReservationsController(repository);
      await controller.load();
      repository.holdCancel = Completer<void>();
      final first = controller.cancel('r1', 'نفد');
      expect(await controller.cancel('r1', 'نفد'), PointsStoreFailure.ignored);
      repository.holdCancel!.complete();
      expect(await first, isNull);
      expect(repository.calls.where((c) => c.startsWith('cancel')), hasLength(1));
    });
  });
}
