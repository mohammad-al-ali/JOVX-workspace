import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/store_locations.dart';

/// [StoreLocationRepository] on `GET /admin/partners/{id}` and
/// `PUT /admin/partners/{id}/stores/{storeId}`.
final class ApiStoreLocationRepository implements StoreLocationRepository {
  ApiStoreLocationRepository(this.api);

  final JovxApi api;

  @override
  Future<List<PartnerStore>> stores(String partnerId) => _call(() async {
    final detail = await api.partnerManagementController.detail(
      partnerId: partnerId,
    );
    return [
      for (final store in detail.stores ?? const <StoreDetail>[])
        if ((store.id ?? '').isNotEmpty) _store(store),
    ];
  });

  @override
  Future<PartnerStore> setLocation(
    String partnerId,
    PartnerStore store,
    double latitude,
    double longitude,
  ) => _call(() async {
    final lat = roundCoordinate(latitude);
    final lng = roundCoordinate(longitude);
    // Every other field goes back as it is: a missing one would clear it.
    await api.partnerManagementController.editStore(
      partnerId: partnerId,
      storeId: store.id,
      body: StoreRequest(
        name: store.name,
        categoryId: store.categoryId,
        cityId: store.cityId,
        addressId: store.addressId,
        addressDetails: store.addressDetails,
        contactPhone: store.contactPhone,
        description: store.description,
        latitude: lat,
        longitude: lng,
      ),
    );
    return store.at(lat, lng);
  });

  static PartnerStore _store(StoreDetail store) => PartnerStore(
    id: store.id!,
    name: store.name ?? '',
    categoryId: store.categoryId ?? '',
    categoryName: store.categoryName ?? '',
    cityId: store.cityId ?? '',
    cityName: store.cityName ?? '',
    addressId: store.addressId ?? '',
    addressName: store.addressName ?? '',
    addressDetails: store.addressDetails,
    contactPhone: store.contactPhone,
    description: store.description,
    status: store.status ?? '',
    latitude: store.latitude?.toDouble(),
    longitude: store.longitude?.toDouble(),
  );

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw StoreLocationException(switch (failure.code) {
        'STORE_NOT_FOUND' ||
        'PARTNER_NOT_FOUND' => StoreLocationFailure.notFound,
        _ when failure.status == 400 => StoreLocationFailure.invalid,
        _ when failure.isNetwork => StoreLocationFailure.network,
        _ when failure.isForbidden => StoreLocationFailure.forbidden,
        _ => StoreLocationFailure.unknown,
      });
    }
  }
}
