import 'dart:async';

import 'package:jovx_admin_flutter/features/partner_store/domain/partner_store.dart';

/// One store kept in memory: every action is recorded in [calls] and changes
/// what the next [load] answers, like the server would.
class FakePartnerStore implements PartnerStoreRepository {
  FakePartnerStore({this.status = 'ACTIVE'});

  final calls = <String>[];
  String status;
  String name = 'محمصة الحارة';
  String categoryId = 'k1';
  String cityId = 'c1';
  String addressId = 'a1';
  String contactPhone = '';
  String instagramUrl = '';
  num? latitude;
  num? longitude;
  List<StoreDay> hours = const [];

  PartnerStoreFailure? loadFails;
  PartnerStoreFailure? actionFails;

  /// Holds the next action until completed, to see the busy state.
  Completer<void>? gate;
  StoreEdit? saved;

  @override
  Future<ManagedStore> load(String partnerId, String storeId) async {
    calls.add('load');
    if (loadFails != null) throw PartnerStoreException(loadFails!);
    return ManagedStore(
      id: storeId,
      name: name,
      categoryId: categoryId,
      categoryName: categoryId == 'k1' ? 'الطعام' : 'الملابس',
      cityId: cityId,
      cityName: cityId == 'c1' ? 'دمشق' : 'حلب',
      addressId: addressId,
      addressName: addressId == 'a1' ? 'المزة' : 'الفرقان',
      contactPhone: contactPhone,
      instagramUrl: instagramUrl,
      latitude: latitude,
      longitude: longitude,
      status: status,
      hours: hours,
    );
  }

  Future<void> _act(String call, void Function() apply) async {
    calls.add(call);
    if (gate != null) await gate!.future;
    if (actionFails != null) throw PartnerStoreException(actionFails!);
    apply();
  }

  @override
  Future<void> save(String partnerId, ManagedStore store, StoreEdit edit) => _act('save', () {
    saved = edit;
    name = edit.name.trim();
    categoryId = edit.categoryId;
    cityId = edit.cityId;
    addressId = edit.addressId;
    contactPhone = edit.contactPhone.trim();
    instagramUrl = edit.instagramUrl.trim();
  });

  @override
  Future<void> setSuspended(String partnerId, String storeId, {required bool suspended}) =>
      _act(suspended ? 'suspend' : 'reactivate', () => status = suspended ? 'SUSPENDED' : 'ACTIVE');

  @override
  Future<void> setHours(String partnerId, String storeId, List<StoreDay> week) =>
      _act('hours', () => hours = week);
}
