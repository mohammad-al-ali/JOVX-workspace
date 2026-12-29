import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_image_upload/testing.dart';
import 'package:jovx_admin_flutter/features/points_store/domain/points_store.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_providers.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_screen.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/product_editor_screen.dart';

import 'points_store_fakes.dart';

Future<void> pump(
  WidgetTester tester,
  FakePointsStore repository, {
  bool canManage = true,
  bool canHandover = true,
  String? picked,
  String? scanned,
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
              canManage: canManage,
              canHandover: canHandover,
              pickImage: () async => picked,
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
Future<void> pumpEditor(
  WidgetTester tester,
  FakePointsStore repository,
  String picture,
) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push<RewardProduct>(
                MaterialPageRoute(
                  builder: (_) => ProductEditorScreen(
                    repository: repository,
                    pickImage: () async => picture,
                  ),
                ),
              ),
              child: const Text('new'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('new'));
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
  group('sections follow the permissions', () {
    testWidgets('manage and hand-over show the three sections', (tester) async {
      await pump(tester, FakePointsStore());
      for (final label in ['المنتجات', 'الحجوزات', 'التسليم']) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('manage alone has no hand-over', (tester) async {
      await pump(tester, FakePointsStore(), canHandover: false);
      expect(find.text('التسليم'), findsNothing);
      expect(find.text('الحجوزات'), findsOneWidget);
    });

    testWidgets('hand-over alone shows only the hand-over', (tester) async {
      await pump(tester, FakePointsStore(), canManage: false);
      expect(find.text('المنتجات'), findsNothing);
      expect(find.text('الحجوزات'), findsNothing);
      expect(find.byKey(const Key('reward-handover-scan')), findsOneWidget);
    });

    testWidgets('without either, nothing is offered', (tester) async {
      await pump(tester, FakePointsStore(), canManage: false, canHandover: false);
      expect(find.text('لا تملك صلاحية في متجر النقاط.'), findsOneWidget);
    });
  });

  group('products', () {
    testWidgets('shows hidden and sold-out products with badges', (tester) async {
      await pump(
        tester,
        FakePointsStore(
          products: [
            sampleProduct('a', name: 'سماعة'),
            sampleProduct('b', name: 'قبعة', stock: 0),
            sampleProduct('c', name: 'كوب', published: false),
          ],
        ),
      );
      expect(find.text('سماعة'), findsOneWidget);
      expect(find.text('قبعة'), findsOneWidget);
      expect(find.text('نفد المخزون'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty list and a failed read have their states', (tester) async {
      final repository = FakePointsStore()
        ..refuseListing = PointsStoreFailure.network;
      await pump(tester, repository);
      expect(find.text('تعذر التحميل. تحقق من الاتصال ثم أعد المحاولة.'), findsOneWidget);
      repository.refuseListing = null;
      await tester.tap(find.byKey(const Key('points-store-retry')));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد منتجات بعد.'), findsOneWidget);
    });

    testWidgets('publish switch saves the visibility', (tester) async {
      final repository = FakePointsStore(products: [sampleProduct('a')]);
      await pump(tester, repository);
      await tester.tap(find.byKey(const Key('reward-product-switch-a')));
      await tester.pumpAndSettle();
      expect(repository.calls.last, 'published a false');
      expect(find.text('مخفي'), findsOneWidget);
    });

    testWidgets('a new product starts at 3 months and takes a picture', (tester) async {
      final repository = FakePointsStore();
      final picture = createTestPicture('gift.png').path;
      await pumpEditor(tester, repository, picture);
      expect(
        tester.widget<TextFormField>(find.byKey(const Key('reward-editor-months'))).controller!.text,
        '3',
      );
      // Empty required fields are refused before anything is sent.
      await tester.tap(find.byKey(const Key('reward-editor-save')));
      await tester.pumpAndSettle();
      expect(find.text('هذا الحقل مطلوب.'), findsWidgets);
      expect(repository.calls.where((c) => c.startsWith('create')), isEmpty);

      await tester.enterText(find.byKey(const Key('reward-editor-name')), 'سماعة');
      await tester.enterText(find.byKey(const Key('reward-editor-price')), '١٠٠');
      await tester.enterText(find.byKey(const Key('reward-editor-stock')), '٤');
      await tester.enterText(find.byKey(const Key('reward-editor-place')), 'الفرع');
      await tester.pump();
      // A filled field drops its error without another save attempt.
      expect(find.text('هذا الحقل مطلوب.'), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('reward-editor-pick-image')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reward-editor-pick-image')));
      await tester.pumpAndSettle();
      // Nothing is taken before the preview is confirmed.
      expect(find.byKey(const Key('image-preview')), findsOneWidget);
      await tester.tap(find.byKey(const Key('image-preview-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reward-editor-picked-image')), findsOneWidget);
      expect(repository.calls.where((c) => c.startsWith('image')), isEmpty);
      await tester.tap(find.byKey(const Key('reward-editor-save')));
      await tester.pumpAndSettle();
      expect(repository.calls, contains('create سماعة 3 true'));
      expect(repository.calls, contains('image new-0 $picture'));
      expect(find.text('أُضيف المنتج.'), findsOneWidget);
    });

    testWidgets('a stock conflict says so, reloads the number, and saves again', (tester) async {
      final repository = FakePointsStore(products: [sampleProduct('a', stock: 5)])
        ..serverStock = 3;
      await pump(tester, repository);
      await tester.tap(find.byKey(const Key('reward-product-a')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reward-editor-stock')), '9');
      await tester.tap(find.byKey(const Key('reward-editor-save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('تغيّر مخزون هذا المنتج'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(find.byKey(const Key('reward-editor-stock'))).controller!.text,
        '3',
      );
      expect(repository.calls, ['products 0', 'update a 9 expected 5', 'product a']);

      await tester.enterText(find.byKey(const Key('reward-editor-stock'), ), '8');
      await tester.tap(find.byKey(const Key('reward-editor-save')));
      await tester.pumpAndSettle();
      expect(repository.calls.last, 'update a 8 expected 3');
      expect(find.byKey(const Key('reward-editor-save')), findsNothing);
    });
  });

  group('reservations', () {
    testWidgets('lists waiting reservations; cancelling needs a reason', (tester) async {
      final repository = FakePointsStore(
        reservations: [
          sampleReservation('r1'),
          sampleReservation('r2', status: ReservationStatus.delivered),
        ],
      );
      await pump(tester, repository);
      await section(tester, 'reservations');
      expect(find.byKey(const Key('reward-reservation-r1')), findsOneWidget);
      expect(find.byKey(const Key('reward-reservation-r2')), findsNothing);

      await tester.tap(find.byKey(const Key('reward-reservation-cancel-r1')));
      await tester.pumpAndSettle();
      FilledButton confirm() =>
          tester.widget<FilledButton>(find.byKey(const Key('reward-cancel-confirm')));
      expect(confirm().onPressed, isNull);
      await tester.enterText(find.byKey(const Key('reward-cancel-reason')), '   ');
      await tester.pump();
      expect(confirm().onPressed, isNull);
      await tester.enterText(find.byKey(const Key('reward-cancel-reason')), 'نفدت القطعة');
      await tester.pump();
      expect(confirm().onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('reward-cancel-confirm')));
      await tester.pumpAndSettle();
      expect(repository.calls.last, 'cancel r1 نفدت القطعة');
      expect(find.byKey(const Key('reward-reservation-r1')), findsNothing);
      expect(find.text('لا توجد حجوزات بانتظار التسليم.'), findsOneWidget);
    });

    testWidgets('backing out of the dialog cancels nothing', (tester) async {
      final repository = FakePointsStore(reservations: [sampleReservation('r1')]);
      await pump(tester, repository);
      await section(tester, 'reservations');
      await tester.tap(find.byKey(const Key('reward-reservation-cancel-r1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('رجوع'));
      await tester.pumpAndSettle();
      expect(repository.calls.where((c) => c.startsWith('cancel')), isEmpty);
    });

    testWidgets('the log filters by status and shows the cancel reason', (tester) async {
      final repository = FakePointsStore(
        reservations: [
          sampleReservation('r1'),
          sampleReservation('r2', status: ReservationStatus.cancelled, reason: 'نفد المخزون'),
        ],
      );
      await pump(tester, repository);
      await section(tester, 'reservations');
      await statusFilter(tester, 'all');
      expect(find.byKey(const Key('reward-reservation-r1')), findsOneWidget);
      expect(find.byKey(const Key('reward-reservation-r2')), findsOneWidget);
      expect(find.text('السبب: نفد المخزون'), findsOneWidget);

      await statusFilter(tester, 'cancelled');
      expect(find.byKey(const Key('reward-reservation-r1')), findsNothing);
      expect(find.byKey(const Key('reward-reservation-r2')), findsOneWidget);
      expect(repository.calls.last, 'reservations cancelled  0');

      await statusFilter(tester, 'all');
      await tester.enterText(find.byType(TextField), 'سارة');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(repository.calls.last, 'reservations null سارة 0');
    });

    testWidgets('an empty log and a failed read show their states', (tester) async {
      final repository = FakePointsStore()
        ..refuseListing = PointsStoreFailure.network;
      await pump(tester, repository);
      await section(tester, 'reservations');
      await statusFilter(tester, 'all');
      expect(find.byKey(const Key('points-store-retry')), findsOneWidget);
      repository.refuseListing = null;
      await tester.tap(find.byKey(const Key('points-store-retry')));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد عمليات مطابقة.'), findsOneWidget);
    });
  });

  group('hand-over', () {
    testWidgets('scans, then confirms several reservations one by one', (tester) async {
      final repository = FakePointsStore()
        ..nextScan = scanOf([pickup('r1', 'سماعة'), pickup('r2', 'قبعة')]);
      await pump(tester, repository, scanned: 'JX2.abc');
      await section(tester, 'handover');
      await tester.tap(find.byKey(const Key('reward-handover-scan')));
      await tester.pumpAndSettle();
      expect(find.text('سارة'), findsOneWidget);
      expect(find.text('سماعة'), findsOneWidget);
      expect(find.text('قبعة'), findsOneWidget);

      for (final id in ['r1', 'r2']) {
        await tester.tap(find.byKey(Key('reward-deliver-$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تأكيد التسليم').last);
        await tester.pumpAndSettle();
      }
      expect(
        repository.calls.where((c) => !c.startsWith('products')),
        ['scan JX2.abc', 'deliver scan-1 r1', 'deliver scan-1 r2'],
      );
      expect(find.text('تم التسليم'), findsNWidgets(2));
    });

    testWidgets('a family code shows the server refusal', (tester) async {
      final repository = FakePointsStore()
        ..refuse = PointsStoreFailure.familyCodeNotAllowed;
      await pump(tester, repository, scanned: 'JX3.fam');
      await section(tester, 'handover');
      await tester.tap(find.byKey(const Key('reward-handover-scan')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reward-handover-error')), findsOneWidget);
      expect(find.textContaining('رمز أحد أفراد العائلة'), findsOneWidget);
    });

    testWidgets('an expired scan returns to the scan screen with its message', (tester) async {
      final repository = FakePointsStore()..nextScan = scanOf([pickup('r1', 'سماعة')]);
      await pump(tester, repository, scanned: 'JX2.abc');
      await section(tester, 'handover');
      await tester.tap(find.byKey(const Key('reward-handover-scan')));
      await tester.pumpAndSettle();
      repository.refuse = PointsStoreFailure.scanExpired;
      await tester.tap(find.byKey(const Key('reward-deliver-r1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد التسليم').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reward-handover-error')), findsOneWidget);
      expect(find.byKey(const Key('reward-handover-r1')), findsNothing);
    });
  });
}
