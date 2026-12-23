import 'package:dio/dio.dart' show FormData, MultipartFile;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/partner_store_repository.dart';

/// [PartnerStoreRepository] on the Spring API with the partner's session:
/// `GET /partner/profile`, `GET /reference-data`, `PUT /partner/stores/{id}`, `/hours` and `/logo`.
final class ApiPartnerStoreRepository implements PartnerStoreRepository {
  ApiPartnerStoreRepository({spring.JovxApi? api}) : _injectedApi = api;

  final spring.JovxApi? _injectedApi;

  spring.JovxApi get _api => _injectedApi ?? appContainer.read(partnerJovxApiProvider);

  @override
  Future<List<PartnerStore>> stores() async {
    try {
      final profile = await _api.partnerManagementController.profile();
      return [for (final s in profile.stores ?? const <spring.StoreDetail>[]) storeFromDetail(s)];
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerStoreOptions> options() async {
    try {
      final r = await _api.partnerController.referenceData();
      return PartnerStoreOptions(
        cities: [for (final c in r.cities ?? const <spring.Reference>[]) PartnerStoreChoice(c.id ?? '', c.name ?? '')],
        addresses: [
          for (final a in r.addresses ?? const <spring.Address>[])
            PartnerStoreAddress(a.id ?? '', a.cityId ?? '', a.name ?? ''),
        ],
        categories: [
          for (final c in r.categories ?? const <spring.Reference>[]) PartnerStoreChoice(c.id ?? '', c.name ?? ''),
        ],
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<void> save(String storeId, PartnerStoreDraft d) async {
    try {
      await _api.partnerManagementController.ownEditStore(
        storeId: storeId,
        body: spring.StoreRequest(
          name: d.name.trim(),
          categoryId: d.categoryId,
          cityId: d.cityId,
          addressId: d.addressId,
          addressDetails: _blankToNull(d.addressDetails),
          contactPhone: _blankToNull(d.contactPhone),
          description: _blankToNull(d.description),
          latitude: d.latitude,
          longitude: d.longitude,
          // Blank clears the link on the server (null would keep the stored one).
          instagramUrl: d.instagramUrl.trim(),
          facebookUrl: d.facebookUrl.trim(),
          websiteUrl: d.websiteUrl.trim(),
        ),
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerStoreLogo> uploadLogo(String storeId, String filePath) async {
    try {
      final view = await _api.storeLogoController.uploadStoreLogo(
        storeId: storeId,
        body: FormData.fromMap({'file': await MultipartFile.fromFile(filePath)}),
      );
      return logoFromView(view.logoUrl, view.pendingLogoUrl, view.logoReviewStatus?.toJson(), view.logoReviewReason);
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerStoreLogo> removeLogo(String storeId) async {
    try {
      final view = await _api.storeLogoController.removeStoreLogo(storeId: storeId);
      return logoFromView(view.logoUrl, view.pendingLogoUrl, view.logoReviewStatus?.toJson(), view.logoReviewReason);
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<void> saveHours(String storeId, List<PartnerDayHours> days) async {
    try {
      await _api.partnerManagementController.ownStoreHours(
        storeId: storeId,
        body: spring.StoreHoursRequest(
          days: [
            for (final d in days)
              spring.DayHours(
                weekday: d.weekday,
                closed: d.closed,
                opensAt: d.closed ? null : d.opensAt,
                closesAt: d.closed ? null : d.closesAt,
              ),
          ],
        ),
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  static String? _blankToNull(String v) {
    final t = v.trim();
    return t.isEmpty ? null : t;
  }
}

/// The server's logo fields as the app's [PartnerStoreLogo]; an unknown status reads as none.
PartnerStoreLogo logoFromView(String? logoUrl, String? pendingLogoUrl, String? status, String? reason) => PartnerStoreLogo(
  logoUrl: logoUrl,
  pendingLogoUrl: pendingLogoUrl,
  status: switch (status) {
    'PENDING' => PartnerLogoStatus.pending,
    'APPROVED' => PartnerLogoStatus.approved,
    'REJECTED' => PartnerLogoStatus.rejected,
    _ => PartnerLogoStatus.none,
  },
  reason: (reason ?? '').trim(),
);

/// "09:00:00" and "09:00" both become "09:00".
String? _hhmm(String? v) => v == null || v.length < 5 ? null : v.substring(0, 5);

PartnerStore storeFromDetail(spring.StoreDetail s) => PartnerStore(
  id: s.id ?? '',
  name: (s.name ?? '').trim(),
  categoryId: s.categoryId ?? '',
  categoryName: (s.categoryName ?? '').trim(),
  cityId: s.cityId ?? '',
  cityName: (s.cityName ?? '').trim(),
  addressId: s.addressId ?? '',
  addressName: (s.addressName ?? '').trim(),
  addressDetails: (s.addressDetails ?? '').trim(),
  contactPhone: (s.contactPhone ?? '').trim(),
  description: (s.description ?? '').trim(),
  status: s.status ?? '',
  logo: logoFromView(s.logoUrl, s.pendingLogoUrl, s.logoReviewStatus?.toJson(), s.logoReviewReason),
  instagramUrl: (s.instagramUrl ?? '').trim(),
  facebookUrl: (s.facebookUrl ?? '').trim(),
  websiteUrl: (s.websiteUrl ?? '').trim(),
  latitude: s.latitude?.toDouble(),
  longitude: s.longitude?.toDouble(),
  hours: [
    for (final h in s.hours ?? const <spring.StoreHours>[])
      PartnerDayHours(
        weekday: h.weekday ?? 0,
        closed: h.closed ?? false,
        opensAt: _hhmm(h.opensAt),
        closesAt: _hhmm(h.closesAt),
      ),
  ]..sort((a, b) => a.weekday.compareTo(b.weekday)),
);
