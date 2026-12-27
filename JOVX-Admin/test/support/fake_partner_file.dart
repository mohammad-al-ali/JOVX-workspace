import 'dart:async';

import 'package:jovx_admin_flutter/features/partner_file/domain/partner_file.dart';
import 'package:jovx_admin_flutter/features/partners_list/domain/partners_list.dart';

/// A partner file kept in memory: every action is recorded in [calls] and
/// changes what the next [load] answers, like the server would.
class FakePartnerFile implements PartnerFileRepository {
  FakePartnerFile({this.status = PartnerStatus.active});

  final calls = <String>[];
  PartnerStatus status;
  String statusReason = '';
  num discount = 15;
  String tier = 'REGULAR';
  DateTime? tierExpiresOn;

  /// Where the contact phone comes from, when another fake owns it.
  String? Function()? contactPhoneOf;
  String? contactPhone;
  List<PartnerStore> stores = const [
    PartnerStore(
      id: 's1',
      name: 'محمصة الحارة',
      category: 'الطعام',
      city: 'دمشق',
      area: 'المزة',
      status: 'ACTIVE',
    ),
  ];
  List<PartnerEmployee> staff = const [
    PartnerEmployee(id: 'e1', name: 'سامر', phone: '0933000111', storeCount: 1),
  ];

  PartnerFileFailure? loadFails;
  PartnerFileFailure? actionFails;
  PartnerFileFailure? employeesFail;

  /// Holds the next action until completed, to see the busy state.
  Completer<void>? gate;

  @override
  Future<PartnerFile> load(String partnerId) async {
    calls.add('load:$partnerId');
    if (loadFails != null) throw PartnerFileException(loadFails!);
    return PartnerFile(
      id: partnerId,
      name: stores.isEmpty ? 'خالد' : stores.first.name,
      ownerName: 'خالد',
      phone: '0944123456',
      status: status,
      statusReason: statusReason,
      discountPercent: discount,
      tier: tier,
      tierExpiresOn: tierExpiresOn,
      pointsPercent: 5,
      contactPhone: contactPhoneOf == null ? contactPhone : contactPhoneOf!(),
      stores: stores,
    );
  }

  @override
  Future<List<PartnerEmployee>> employees(String partnerId) async {
    calls.add('employees');
    if (employeesFail != null) throw PartnerFileException(employeesFail!);
    return staff;
  }

  Future<void> _act(String call, void Function() apply) async {
    calls.add(call);
    if (gate != null) await gate!.future;
    if (actionFails != null) throw PartnerFileException(actionFails!);
    apply();
  }

  @override
  Future<void> activate(String partnerId) => _act('activate', () => status = PartnerStatus.active);

  @override
  Future<void> suspend(String partnerId, String reason) => _act('suspend:$reason', () {
    status = PartnerStatus.suspended;
    statusReason = reason;
  });

  @override
  Future<void> reactivate(String partnerId) => _act('reactivate', () {
    status = PartnerStatus.active;
    statusReason = '';
  });

  @override
  Future<void> terminate(String partnerId, String reason) => _act('terminate:$reason', () {
    status = PartnerStatus.terminated;
    statusReason = reason;
  });

  @override
  Future<void> setDiscount(String partnerId, num percent) =>
      _act('discount:$percent', () => discount = percent);

  String? lastPin;

  @override
  Future<void> resetPin(String partnerId, String pin) => _act('pin', () => lastPin = pin);

  @override
  Future<void> setEmployeeSuspended(
    String partnerId,
    String employeeId, {
    required bool suspended,
    String reason = '',
  }) => _act('employee:$employeeId:${suspended ? 'stop:$reason' : 'lift'}', () {
    staff = [
      for (final e in staff)
        e.id == employeeId
            ? PartnerEmployee(
                id: e.id,
                name: e.name,
                phone: e.phone,
                storeCount: e.storeCount,
                active: !suspended,
                suspendedByAdministration: suspended,
                administrationReason: suspended ? reason : '',
              )
            : e,
    ];
  });
}
