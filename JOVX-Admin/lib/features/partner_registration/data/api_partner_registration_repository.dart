import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/partner_registration.dart';

/// [PartnerRegistrationRepository] on `GET /reference-data`,
/// `POST /admin/partners` and `POST /admin/partners/{id}/activate`.
final class ApiPartnerRegistrationRepository implements PartnerRegistrationRepository {
  ApiPartnerRegistrationRepository(this.api);

  final JovxApi api;

  @override
  Future<RegistrationOptions> options() async {
    try {
      final data = await api.partnerController.referenceData();
      LookupOption? option(Reference r) => (r.id ?? '').isEmpty ? null : LookupOption(r.id!, (r.name ?? '').trim().isEmpty ? r.id! : r.name!.trim());
      return RegistrationOptions(
        cities: [for (final c in data.cities ?? const <Reference>[]) ?option(c)],
        categories: [for (final c in data.categories ?? const <Reference>[]) ?option(c)],
        addresses: [
          for (final a in data.addresses ?? const <Address>[])
            if ((a.id ?? '').isNotEmpty && (a.cityId ?? '').isNotEmpty)
              AddressOption(a.id!, a.cityId!, (a.name ?? '').trim().isEmpty ? a.id! : a.name!.trim()),
        ],
        defaultCityId: data.defaults?.cityId,
        defaultAddressId: data.defaults?.addressId,
      );
    } on DioException catch (error) {
      throw PartnerRegistrationException(_reason(ApiFailure.from(error)));
    }
  }

  @override
  Future<String> register(NewPartner partner) async {
    final String id;
    try {
      final created = await api.partnerController.create2(
        body: RegisterPartnerRequest(
          userName: partner.name.trim(),
          storeName: partner.name.trim(),
          categoryId: partner.categoryId,
          phone: partner.phone.trim(),
          pin: partner.pin.trim(),
          discountPercent: partner.discountPercent,
          cityId: partner.cityId,
          addressId: partner.addressId,
          addressDetails: partner.addressDetails.trim().isEmpty ? null : partner.addressDetails.trim(),
          // Only trimmed: the server accepts local numbers and decides validity.
          partnerContactPhone: partner.contactPhone.trim().isEmpty ? null : partner.contactPhone.trim(),
        ),
      );
      id = created.partnerId ?? '';
      if (id.isEmpty) throw const PartnerRegistrationException(PartnerRegistrationFailure.unknown);
    } on DioException catch (error) {
      throw PartnerRegistrationException(_reason(ApiFailure.from(error)));
    }
    try {
      await activate(id);
    } on PartnerRegistrationException catch (error) {
      throw PartnerNotActivatedException(id, error.reason);
    }
    return id;
  }

  @override
  Future<void> activate(String partnerId) async {
    try {
      await api.partnerController.activate(id: partnerId);
    } on DioException catch (error) {
      throw PartnerRegistrationException(_reason(ApiFailure.from(error)));
    }
  }

  static PartnerRegistrationFailure _reason(ApiFailure failure) => switch (failure.code) {
    'INVALID_LOCATION_OR_CATEGORY' => PartnerRegistrationFailure.invalidLocationOrCategory,
    'PHONE_ALREADY_REGISTERED' => PartnerRegistrationFailure.phoneTaken,
    'INVALID_PHONE_NUMBER' => PartnerRegistrationFailure.invalidPhone,
    'INVALID_DISCOUNT_PRECISION' => PartnerRegistrationFailure.invalidDiscount,
    'PIN_TOO_WEAK' => PartnerRegistrationFailure.weakPin,
    _ when failure.isNetwork => PartnerRegistrationFailure.network,
    _ when failure.isUnauthenticated => PartnerRegistrationFailure.sessionEnded,
    _ when failure.isForbidden => PartnerRegistrationFailure.forbidden,
    // A taken phone surfaces as a unique-key conflict (409 CONFLICT) on create.
    _ when failure.status == 409 && failure.code == 'CONFLICT' => PartnerRegistrationFailure.phoneTaken,
    _ when failure.status == 400 => PartnerRegistrationFailure.invalidRequest,
    _ => PartnerRegistrationFailure.unknown,
  };
}
