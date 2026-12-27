import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_store/domain/partner_store.dart';
import 'package:jovx_admin_flutter/features/partner_store/presentation/partner_store_controller.dart';

import '../../support/fake_partner_store.dart';

const _edit = StoreEdit(name: 'محمصة الحي', categoryId: 'k1', cityId: 'c1', addressId: 'a1');

void main() {
  test('load reads the store; a failure keeps nothing and says why', () async {
    final controller = PartnerStoreController(FakePartnerStore(), 'p1', 's1');
    await controller.load();
    expect(controller.store!.name, 'محمصة الحارة');
    expect(controller.changed, isFalse);

    final failing = PartnerStoreController(
      FakePartnerStore()..loadFails = PartnerStoreFailure.network,
      'p1',
      's1',
    );
    await failing.load();
    expect(failing.store, isNull);
    expect(failing.loadFailure, PartnerStoreFailure.network);
  });

  test('an action reads the store again and marks the partner file stale', () async {
    final repo = FakePartnerStore();
    final controller = PartnerStoreController(repo, 'p1', 's1');
    await controller.load();
    expect(await controller.setSuspended(true), isNull);
    expect(controller.store!.suspended, isTrue);
    expect(controller.changed, isTrue);
    expect(repo.calls, ['load', 'suspend', 'load']);
  });

  test('a refused action reports its reason and changes nothing', () async {
    final repo = FakePartnerStore()..actionFails = PartnerStoreFailure.forbidden;
    final controller = PartnerStoreController(repo, 'p1', 's1');
    await controller.load();
    expect(await controller.save(_edit), PartnerStoreFailure.forbidden);
    expect(controller.store!.name, 'محمصة الحارة');
    expect(controller.changed, isFalse);
    expect(controller.busy, isFalse);
  });

  test('no second action starts while one runs', () async {
    final repo = FakePartnerStore()..gate = Completer<void>();
    final controller = PartnerStoreController(repo, 'p1', 's1');
    await controller.load();
    final first = controller.save(_edit);
    expect(controller.busy, isTrue);
    expect(await controller.setSuspended(true), PartnerStoreFailure.unknown);
    repo.gate!.complete();
    expect(await first, isNull);
    expect(controller.store!.name, 'محمصة الحي');
    expect(repo.calls, ['load', 'save', 'load']);
  });

  test('the week is saved whole', () async {
    final repo = FakePartnerStore();
    final controller = PartnerStoreController(repo, 'p1', 's1');
    await controller.load();
    final week = [
      for (var weekday = 1; weekday <= 7; weekday++)
        weekday == 5 ? StoreDay.closed(weekday) : StoreDay(weekday, opensAt: '09:00', closesAt: '21:00'),
    ];
    expect(await controller.setHours(week), isNull);
    expect(controller.store!.hours, hasLength(7));
    expect(controller.store!.hours[4].closed, isTrue);
  });

  test('a day is valid unless it opens and closes at the same minute', () {
    expect(const StoreDay.closed(1).valid, isTrue);
    expect(const StoreDay(1, opensAt: '09:00', closesAt: '21:00').valid, isTrue);
    expect(const StoreDay(1, opensAt: '09:00', closesAt: '09:00').valid, isFalse);
    expect(const StoreDay(1, opensAt: '18:00', closesAt: '02:00').pastMidnight, isTrue);
    expect(const StoreDay(1, opensAt: '09:00', closesAt: '21:00').pastMidnight, isFalse);
  });
}
