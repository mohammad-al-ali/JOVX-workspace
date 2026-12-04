import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/featured_partners.dart';
import '../domain/partner_directory.dart';

/// The public stores directory from the Spring API (`GET /public/stores`), and
/// the Home featured partners (`GET /public/home/featured-partners`).
class SpringPartnerDirectoryRepository
    implements PartnerDirectoryRepository, FeaturedPartnersRepository {
  static const pageSize = 50;

  /// The server sends at most 6 featured partners.
  static const featuredLimit = 6;

  final spring.JovxApi? _api;
  const SpringPartnerDirectoryRepository({spring.JovxApi? api}) : _api = api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    String? query,
  }) async {
    final located = latitude != null && longitude != null;
    final text = query?.trim() ?? '';
    try {
      final answer = await _client.publicPartnerController.publicStores(
        q: text.isEmpty ? null : text,
        lat: located ? latitude : null,
        lng: located ? longitude : null,
        offset: offset,
        limit: pageSize,
      );
      return DirectoryPage(
        [
          for (final item in answer.items ?? const <spring.PublicStoreItem>[])
            ?_store(item),
        ],
        total: answer.total ?? 0,
      );
    } on DioException catch (error) {
      // A server from before the partner tiers release has no such route; it
      // answers 404, or 401/403 because unknown paths are not public there.
      // The real route is public, so it never answers those.
      final status = error.response?.statusCode;
      if (const {401, 403, 404, 405}.contains(status)) {
        throw const PartnerDirectoryUnavailable();
      }
      throw legacyApiException(error);
    }
  }

  @override
  Future<List<FeaturedPartner>> featured({int limit = featuredLimit}) async {
    try {
      final answer = await _client.publicPartnerController
          .publicFeaturedPartners(limit: limit.clamp(1, featuredLimit));
      return [
        for (final item
            in answer.items ?? const <spring.FeaturedPartnerItem>[])
          ?_featured(item),
      ];
    } on DioException catch (error) {
      // Same as the directory: an older server has no such route.
      if (const {401, 403, 404, 405}.contains(error.response?.statusCode)) {
        return const [];
      }
      throw legacyApiException(error);
    }
  }

  static FeaturedPartner? _featured(spring.FeaturedPartnerItem item) {
    final id = item.storeId, name = item.name;
    final tier = PartnerTier.parse(item.tier);
    // Only gold, silver and bronze partners belong on the strip.
    if (id == null || name == null || name.trim().isEmpty || tier == null) {
      return null;
    }
    return FeaturedPartner(
      store: DirectoryStore(
        id: id,
        name: name,
        category: item.category ?? '',
        discountPercent: item.discountPercent?.toDouble() ?? 0,
        tier: tier,
        cityName: item.cityName ?? '',
        logoUrl: item.logoUrl,
        partnerId: item.partnerId,
        ratingAverage: item.ratingAverage?.toDouble(),
        ratingCount: item.ratingCount ?? 0,
      ),
      storeCount: item.storeCount ?? 1,
    );
  }

  static DirectoryStore? _store(spring.PublicStoreItem item) {
    final id = item.id, name = item.name;
    if (id == null || name == null || name.trim().isEmpty) return null;
    final lat = item.latitude?.toDouble(), lng = item.longitude?.toDouble();
    final located = lat != null && lng != null;
    return DirectoryStore(
      id: id,
      name: name,
      category: item.category ?? '',
      discountPercent: item.discountPercent?.toDouble() ?? 0,
      tier: PartnerTier.parse(item.tier),
      cityName: item.cityName ?? '',
      addressName: item.addressName ?? '',
      contactPhone: item.contactPhone ?? '',
      description: item.description ?? '',
      logoUrl: item.logoUrl,
      latitude: located ? lat : null,
      longitude: located ? lng : null,
      distanceMeters: item.distanceMeters,
      partnerId: item.partnerId,
      ratingAverage: item.ratingAverage?.toDouble(),
      ratingCount: item.ratingCount ?? 0,
    );
  }
}
