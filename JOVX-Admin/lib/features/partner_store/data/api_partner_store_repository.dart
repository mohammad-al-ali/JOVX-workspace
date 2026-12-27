import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/partner_store.dart';

/// [PartnerStoreRepository] on `GET /admin/partners/{id}` and
/// `PUT /admin/partners/{id}/stores/{storeId}`, `/status`, `/hours`.
final class ApiPartnerStoreRepository implements PartnerStoreRepository {
  ApiPartnerStoreRepository(this.api);

  final JovxApi api;

  PartnerManagementControllerClient get _partners => api.partnerManagementController;

  @override
  Future<ManagedStore> load(String partnerId, String storeId) => _call(() async {
    final detail = await _partners.detail(partnerId: partnerId);
    for (final store in detail.stores ?? const <StoreDetail>[]) {
      if (store.id == storeId) return _store(store);
    }
    throw const PartnerStoreException(PartnerStoreFailure.notFound);
  });

  @override
  Future<void> save(String partnerId, ManagedStore store, StoreEdit edit) => _call(
    () => _partners.editStore(
      partnerId: partnerId,
      storeId: store.id,
      body: StoreRequest(
        name: edit.name.trim(),
        categoryId: edit.categoryId,
        cityId: edit.cityId,
        addressId: edit.addressId,
        addressDetails: _blankToNull(edit.addressDetails),
        contactPhone: _blankToNull(edit.contactPhone),
        description: _blankToNull(edit.description),
        // The map point has its own screen: a missing one would clear it.
        latitude: store.latitude,
        longitude: store.longitude,
        // An empty link clears the stored one; the server keeps a missing one.
        instagramUrl: edit.instagramUrl.trim(),
        facebookUrl: edit.facebookUrl.trim(),
        websiteUrl: edit.websiteUrl.trim(),
      ),
    ),
  );

  @override
  Future<void> setSuspended(String partnerId, String storeId, {required bool suspended}) => _call(
    () => _partners.storeStatus(
      partnerId: partnerId,
      storeId: storeId,
      body: StatusRequest(status: suspended ? 'SUSPENDED' : 'ACTIVE'),
    ),
  );

  @override
  Future<void> setHours(String partnerId, String storeId, List<StoreDay> week) => _call(
    () => _partners.storeHours(
      partnerId: partnerId,
      storeId: storeId,
      body: StoreHoursRequest(
        days: [
          for (final day in week)
            DayHours(
              weekday: day.weekday,
              closed: day.closed,
              opensAt: day.closed ? null : day.opensAt,
              closesAt: day.closed ? null : day.closesAt,
            ),
        ],
      ),
    ),
  );

  static ManagedStore _store(StoreDetail store) => ManagedStore(
    id: store.id!,
    name: (store.name ?? '').trim(),
    categoryId: store.categoryId ?? '',
    categoryName: (store.categoryName ?? '').trim(),
    cityId: store.cityId ?? '',
    cityName: (store.cityName ?? '').trim(),
    addressId: store.addressId ?? '',
    addressName: (store.addressName ?? '').trim(),
    addressDetails: (store.addressDetails ?? '').trim(),
    contactPhone: (store.contactPhone ?? '').trim(),
    description: (store.description ?? '').trim(),
    latitude: store.latitude,
    longitude: store.longitude,
    instagramUrl: (store.instagramUrl ?? '').trim(),
    facebookUrl: (store.facebookUrl ?? '').trim(),
    websiteUrl: (store.websiteUrl ?? '').trim(),
    status: store.status ?? '',
    hours: [
      for (final day in store.hours ?? const <StoreHours>[])
        if (day.weekday != null)
          (day.closed ?? false)
              ? StoreDay.closed(day.weekday!)
              : StoreDay(day.weekday!, opensAt: _hhmm(day.opensAt), closesAt: _hhmm(day.closesAt)),
    ]..sort((a, b) => a.weekday.compareTo(b.weekday)),
  );

  /// The server sends `HH:mm:ss`; the app shows and sends `HH:mm`.
  static String? _hhmm(String? time) =>
      time == null || time.length < 5 ? null : time.substring(0, 5);

  static String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw PartnerStoreException(switch (failure.code) {
        'PARTNER_NOT_FOUND' || 'STORE_NOT_FOUND' => PartnerStoreFailure.notFound,
        'STORE_PENDING_ACTIVATION' => PartnerStoreFailure.pendingActivation,
        'INVALID_STORE_NAME' => PartnerStoreFailure.invalidName,
        'INVALID_LOCATION_OR_CATEGORY' => PartnerStoreFailure.invalidLocationOrCategory,
        'INVALID_INSTAGRAM_URL' => PartnerStoreFailure.invalidInstagram,
        'INVALID_FACEBOOK_URL' => PartnerStoreFailure.invalidFacebook,
        'INVALID_WEBSITE_URL' => PartnerStoreFailure.invalidWebsite,
        'INVALID_STORE_HOURS' => PartnerStoreFailure.invalidHours,
        _ when failure.isNetwork => PartnerStoreFailure.network,
        _ when failure.isUnauthenticated => PartnerStoreFailure.sessionEnded,
        _ when failure.isForbidden => PartnerStoreFailure.forbidden,
        _ when failure.status == 400 => PartnerStoreFailure.invalidRequest,
        _ => PartnerStoreFailure.unknown,
      });
    }
  }
}
