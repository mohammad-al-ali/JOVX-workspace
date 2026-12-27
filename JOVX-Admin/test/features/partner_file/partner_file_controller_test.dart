import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_file/domain/partner_file.dart';
import 'package:jovx_admin_flutter/features/partner_file/presentation/partner_file_controller.dart';
import 'package:jovx_admin_flutter/features/partners_list/domain/partners_list.dart';

import '../../support/fake_partner_file.dart';

void main() {
  test('load reads the partner; a failure keeps nothing and says why', () async {
    final repo = FakePartnerFile();
    final controller = PartnerFileController(repo, 'p1');
    await controller.load();
    expect(controller.file!.name, 'محمصة الحارة');
    expect(controller.loadFailure, isNull);
    expect(controller.changed, isFalse);

    final failing = PartnerFileController(FakePartnerFile()..loadFails = PartnerFileFailure.network, 'p1');
    await failing.load();
    expect(failing.file, isNull);
    expect(failing.loadFailure, PartnerFileFailure.network);
  });

  test('an action reads the partner again and marks the list stale', () async {
    final repo = FakePartnerFile();
    final controller = PartnerFileController(repo, 'p1');
    await controller.load();
    expect(await controller.suspend('مخالفة'), isNull);
    expect(controller.file!.status, PartnerStatus.suspended);
    expect(controller.file!.statusReason, 'مخالفة');
    expect(controller.changed, isTrue);
    expect(repo.calls, ['load:p1', 'suspend:مخالفة', 'load:p1']);
  });

  test('a refused action reports its reason and changes nothing', () async {
    final repo = FakePartnerFile()..actionFails = PartnerFileFailure.forbidden;
    final controller = PartnerFileController(repo, 'p1');
    await controller.load();
    expect(await controller.terminate('سبب'), PartnerFileFailure.forbidden);
    expect(controller.file!.status, PartnerStatus.active);
    expect(controller.changed, isFalse);
    expect(controller.busy, isFalse);
  });

  test('no second action starts while one runs', () async {
    final repo = FakePartnerFile()..gate = Completer<void>();
    final controller = PartnerFileController(repo, 'p1');
    await controller.load();
    final first = controller.setDiscount(20);
    expect(controller.busy, isTrue);
    expect(await controller.setDiscount(30), PartnerFileFailure.unknown);
    repo.gate!.complete();
    expect(await first, isNull);
    expect(controller.file!.discountPercent, 20);
    expect(repo.calls.where((c) => c.startsWith('discount')), ['discount:20']);
  });

  test('a PIN reset does not read the partner again', () async {
    final repo = FakePartnerFile();
    final controller = PartnerFileController(repo, 'p1');
    await controller.load();
    expect(await controller.resetPin('274951'), isNull);
    expect(repo.lastPin, '274951');
    expect(repo.calls, ['load:p1', 'pin']);
  });

  test('employees are read on demand and again after a stop', () async {
    final repo = FakePartnerFile();
    final controller = PartnerFileController(repo, 'p1');
    expect(controller.employees, isNull);
    await controller.loadEmployees();
    final employee = controller.employees!.single;
    expect(employee.active, isTrue);
    expect(await controller.setEmployeeSuspended(employee, suspended: true, reason: 'شكوى'), isNull);
    expect(controller.employees!.single.suspendedByAdministration, isTrue);
    expect(repo.calls, ['employees', 'employee:e1:stop:شكوى', 'employees']);
  });

  test('a failed employees read is kept apart from the partner', () async {
    final repo = FakePartnerFile()..employeesFail = PartnerFileFailure.network;
    final controller = PartnerFileController(repo, 'p1');
    await controller.load();
    await controller.loadEmployees();
    expect(controller.employees, isNull);
    expect(controller.employeesFailure, PartnerFileFailure.network);
    expect(controller.file, isNotNull);
  });
}
