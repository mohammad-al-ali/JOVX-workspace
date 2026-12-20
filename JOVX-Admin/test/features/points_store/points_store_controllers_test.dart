import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/points_store/domain/points_store.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/handover_controller.dart';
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

void main() {
  group('products', () {
    test('lists page by page, hidden and sold-out ones included', () async {
      final repository = FakePointsStore(
        products: [
          sampleProduct('a'),
          sampleProduct('b', stock: 0),
          sampleProduct('c', published: false),
        ],
      );
      final controller = ProductsController(repository);
      await controller.load();
      expect(controller.items.map((p) => p.id), ['a', 'b']);
      expect(controller.hasMore, isTrue);
      await controller.loadMore();
      expect(controller.items.map((p) => p.id), ['a', 'b', 'c']);
      expect(controller.hasMore, isFalse);
      expect(repository.calls, ['products 0', 'products 2']);
    });

    test('a failed read is reported and can be retried', () async {
      final repository = FakePointsStore(products: [sampleProduct('a')])
        ..refuseListing = PointsStoreFailure.network;
      final controller = ProductsController(repository);
      await controller.load();
      expect(controller.failed, isTrue);
      repository.refuseListing = null;
      await controller.load();
      expect(controller.failed, isFalse);
      expect(controller.items, hasLength(1));
    });

    test('publishing and hiding show the server answer', () async {
      final repository = FakePointsStore(products: [sampleProduct('a')]);
      final controller = ProductsController(repository);
      await controller.load();
      expect(await controller.setPublished(controller.items.single, false), isNull);
      expect(controller.items.single.published, isFalse);
      repository.refuse = PointsStoreFailure.forbidden;
      expect(
        await controller.setPublished(controller.items.single, true),
        PointsStoreFailure.forbidden,
      );
      expect(controller.items.single.published, isFalse);
    });
  });

  group('editor', () {
    test('creates a product and uploads its picture', () async {
      final repository = FakePointsStore();
      final editor = ProductEditorController(repository);
      final result = await editor.save(_draft, published: true, imagePath: 'a.png');
      expect(result.ok, isTrue);
      expect(result.product!.imageUrl, 'http://test/a.png');
      expect(repository.calls, ['create سماعة جديدة 3 true', 'image new-0 a.png']);
    });

    test('a product without a picture is saved as it is', () async {
      final repository = FakePointsStore();
      final result = await ProductEditorController(repository).save(
        _draft,
        published: false,
      );
      expect(result.ok, isTrue);
      expect(result.product!.imageUrl, isNull);
      expect(result.product!.published, isFalse);
      expect(repository.calls, ['create سماعة جديدة 3 false']);
    });

    test('a refused picture keeps the saved product', () async {
      final repository = FakePointsStore()
        ..refuseImage = PointsStoreFailure.imageTooLarge;
      final editor = ProductEditorController(repository);
      final result = await editor.save(_draft, published: true, imagePath: 'big.png');
      expect(result.failure, isNull);
      expect(result.imageFailure, PointsStoreFailure.imageTooLarge);
      expect(result.ok, isFalse);
      expect(result.product, isNotNull);
      expect(repository.products_, hasLength(1));
    });

    test('an edit sends the stock the screen showed as expected', () async {
      final repository = FakePointsStore(products: [sampleProduct('a', stock: 5)]);
      final editor = ProductEditorController(repository, product: sampleProduct('a', stock: 5));
      final result = await editor.save(_draft, published: true);
      expect(result.ok, isTrue);
      expect(repository.calls.single, 'update a 9 expected 5');
      expect(editor.expectedStock, 9);
    });

    test('a stock conflict saves nothing and reloads the current stock', () async {
      final repository = FakePointsStore(products: [sampleProduct('a', stock: 5)])
        ..serverStock = 3;
      final editor = ProductEditorController(repository, product: sampleProduct('a', stock: 5));
      final result = await editor.save(_draft, published: true);
      expect(result.failure, PointsStoreFailure.stockChanged);
      expect(editor.expectedStock, 3);
      expect(editor.product!.stock, 3);
      expect(repository.calls, ['update a 9 expected 5', 'product a']);
      // Saving again with the reloaded number goes through.
      final again = await editor.save(_draft, published: true);
      expect(again.ok, isTrue);
      expect(repository.calls.last, 'update a 9 expected 3');
    });
  });

  group('reservations', () {
    test('the waiting list asks only READY and drops a cancelled one', () async {
      final repository = FakePointsStore(
        reservations: [
          sampleReservation('r1'),
          sampleReservation('r2', status: ReservationStatus.delivered),
          sampleReservation('r3'),
        ],
      );
      final controller = ReservationsController(
        repository,
        fixedStatus: ReservationStatus.ready,
      );
      await controller.load();
      expect(controller.items.map((r) => r.id), ['r1', 'r3']);
      expect(await controller.cancel('r1', ' نفد '), isNull);
      expect(repository.calls.last, 'cancel r1 نفد');
      expect(controller.items.map((r) => r.id), ['r3']);
    });

    test('the log filters by status and by search', () async {
      final repository = FakePointsStore(
        reservations: [
          sampleReservation('r1'),
          sampleReservation('r2', status: ReservationStatus.expired, name: 'ليلى'),
        ],
      );
      final controller = ReservationsController(repository);
      await controller.load();
      expect(controller.items, hasLength(2));
      await controller.setFilter(ReservationStatus.expired);
      expect(controller.items.map((r) => r.id), ['r2']);
      await controller.setFilter(null);
      await controller.setSearch(' سارة ');
      expect(controller.items.map((r) => r.id), ['r1']);
      expect(repository.calls.last, 'reservations null سارة 0');
    });

    test('a cancelled reservation stays in the log with its new state', () async {
      final repository = FakePointsStore(reservations: [sampleReservation('r1')]);
      final controller = ReservationsController(repository);
      await controller.load();
      await controller.cancel('r1', 'نفد');
      expect(controller.items.single.status, ReservationStatus.cancelled);
      expect(controller.items.single.cancelReason, 'نفد');
    });

    test('a refused cancellation is returned and keeps the list', () async {
      final repository = FakePointsStore(reservations: [sampleReservation('r1')]);
      final controller = ReservationsController(repository);
      await controller.load();
      repository.refuse = PointsStoreFailure.alreadyDelivered;
      expect(await controller.cancel('r1', 'x'), PointsStoreFailure.alreadyDelivered);
      expect(controller.items.single.status, ReservationStatus.ready);
    });
  });

  group('hand-over', () {
    test('several reservations are delivered from one scan', () async {
      final repository = FakePointsStore()
        ..nextScan = scanOf([pickup('r1', 'سماعة'), pickup('r2', 'قبعة')]);
      final controller = HandoverController(repository);
      await controller.readCode(' JX2.abc ');
      expect(controller.scan!.member.name, 'سارة');
      expect(await controller.deliver('r1'), isNull);
      expect(await controller.deliver('r2'), isNull);
      expect(controller.deliveredIds, {'r1', 'r2'});
      expect(repository.calls, [
        'scan JX2.abc',
        'deliver scan-1 r1',
        'deliver scan-1 r2',
      ]);
    });

    test('a refused code shows its refusal and no scan', () async {
      final repository = FakePointsStore()
        ..refuse = PointsStoreFailure.familyCodeNotAllowed;
      final controller = HandoverController(repository);
      await controller.readCode('JX3.x');
      expect(controller.scan, isNull);
      expect(controller.failure, PointsStoreFailure.familyCodeNotAllowed);
    });

    test('an expired scan sends staff back to scan again', () async {
      final repository = FakePointsStore()..nextScan = scanOf([pickup('r1', 'سماعة')]);
      final controller = HandoverController(repository);
      await controller.readCode('JX2.abc');
      repository.refuse = PointsStoreFailure.scanExpired;
      expect(await controller.deliver('r1'), PointsStoreFailure.scanExpired);
      expect(controller.scan, isNull);
      expect(controller.failure, PointsStoreFailure.scanExpired);
      expect(controller.deliveredIds, isEmpty);
    });

    test('a reservation delivered meanwhile counts as delivered', () async {
      final repository = FakePointsStore()..nextScan = scanOf([pickup('r1', 'سماعة')]);
      final controller = HandoverController(repository);
      await controller.readCode('JX2.abc');
      repository.refuse = PointsStoreFailure.alreadyDelivered;
      expect(await controller.deliver('r1'), PointsStoreFailure.alreadyDelivered);
      expect(controller.deliveredIds, {'r1'});
      expect(controller.scan, isNotNull);
    });
  });
}
