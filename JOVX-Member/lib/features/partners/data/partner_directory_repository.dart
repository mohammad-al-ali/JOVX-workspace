import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/config/api_config.dart';
import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/featured_partners.dart';
import '../domain/partner_directory.dart';

/// The public stores directory from the Spring API (`GET /public/stores`), and
/// the Home featured partners (`GET /public/home/featured-partners`).
class SpringPartnerDirectoryRepository
    implements PartnerDirectoryRepository, FeaturedPartnersRepository {
  /// The most stores the server sends in one page.
  static const pageSize = 50;

  /// The server sends at most 6 featured partners.
  static const featuredLimit = 6;

  final spring.JovxApi? _api;
  final String? _baseUrl;
  const SpringPartnerDirectoryRepository({spring.JovxApi? api, String? baseUrl})
    : _api = api,
      _baseUrl = baseUrl;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async {
    final located = latitude != null && longitude != null;
    final text = filters.text.trim();
    if (seed != null && (seed < 0 || seed > DirectoryFilters.maxSeed)) {
      throw RangeError.range(seed, 0, DirectoryFilters.maxSeed, 'seed');
    }
    // The random order belongs to the page's original state alone, and needs
    // the seed of its listing: anything else is the server's own order.
    final random = filters.isRandomListing && seed != null;
    // The server refuses NEAREST without a location; the screen asks for one
    // first, and without it the default order stands.
    final sort = switch (filters.sort) {
      DirectorySort.recommended => random ? 'RANDOM' : null,
      DirectorySort.nearest => located ? 'NEAREST' : null,
      DirectorySort.discount => 'DISCOUNT_DESC',
    };
    final tier = switch (filters.tier) {
      DirectoryTierFilter.any => null,
      DirectoryTierFilter.featured => 'FEATURED',
    };
    final size = (limit ?? pageSize).clamp(1, pageSize);
    try {
      // The favourites are the signed-in account's own: only its route can
      // narrow to them. Everything else is the public list.
      final answer = filters.favouritesOnly
          ? await _client.memberPartnerController.memberStores(
              q: text.isEmpty ? null : text,
              categoryId: filters.categoryId,
              tier: tier,
              sort: sort,
              favouritesOnly: true,
              lat: located ? latitude : null,
              lng: located ? longitude : null,
              offset: offset,
              limit: size,
            )
          : await _client.publicPartnerController.publicStores(
              q: text.isEmpty ? null : text,
              categoryId: filters.categoryId,
              tier: tier,
              sort: sort,
              seed: random ? seed : null,
              lat: located ? latitude : null,
              lng: located ? longitude : null,
              offset: offset,
              limit: size,
            );
      return DirectoryPage([
        for (final item in answer.items ?? const <spring.PublicStoreItem>[])
          ?_store(item),
      ], total: answer.total ?? 0);
    } on DioException catch (error) {
      // A server from before the partner tiers release has no such route; it
      // answers 404, or 401/403 because unknown paths are not public there.
      // The real route is public, so it never answers those. The member's
      // route does (a session that ended), and that is not "no directory".
      final status = error.response?.statusCode;
      if (!filters.favouritesOnly &&
          const {401, 403, 404, 405}.contains(status)) {
        throw const PartnerDirectoryUnavailable();
      }
      throw legacyApiException(error);
    }
  }

  @override
  Future<List<StoreCategory>> categories() async {
    try {
      final answer = await _client.publicPartnerController
          .publicStoreCategories();
      return [
        for (final item in answer.items)
          if (item.name.trim().isNotEmpty)
            StoreCategory(
              id: item.id,
              name: item.name.trim(),
              iconUrl: _absolute(item.iconUrl),
              storeCount: item.storeCount,
            ),
      ];
    } on DioException catch (error) {
      // An older server has no such route: no category chips.
      if (const {401, 403, 404, 405}.contains(error.response?.statusCode)) {
        return const [];
      }
      throw legacyApiException(error);
    }
  }

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async {
    final located = latitude != null && longitude != null;
    try {
      final item = await _client.publicPartnerController.publicStore(
        storeId: storeId,
        lat: located ? latitude : null,
        lng: located ? longitude : null,
      );
      return _store(item);
    } on DioException catch (error) {
      final failure = legacyApiException(error);
      // An unknown or hidden store. Any other 404 (a server without the
      // route) is a failure, not "no such store".
      if (failure.code == 'STORE_NOT_FOUND') return null;
      throw failure;
    }
  }

  /// Local image storage answers a path on the API server.
  String? _absolute(String? url) {
    final value = url?.trim() ?? '';
    if (value.isEmpty) return null;
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final base = _baseUrl ?? ApiConfig.baseUrl;
    return value.startsWith('/') ? '$base$value' : '$base/$value';
  }

  @override
  Future<List<FeaturedPartner>> featured({
    int limit = featuredLimit,
    double? latitude,
    double? longitude,
  }) async {
    // The server wants both or neither.
    final located = latitude != null && longitude != null;
    try {
      final answer = await _client.publicPartnerController
          .publicFeaturedPartners(
            limit: limit.clamp(1, featuredLimit),
            lat: located ? latitude : null,
            lng: located ? longitude : null,
          );
      return [
        for (final item in answer.items ?? const <spring.FeaturedPartnerItem>[])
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
        // The nearest of the partner's stores; the card has no address or
        // coordinates of its own to place it.
        distanceMeters: item.distanceMeters,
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
      addressDetails: item.addressDetails?.trim() ?? '',
      contactPhone: item.contactPhone ?? '',
      whatsappPhone: item.whatsappPhone?.trim() ?? '',
      description: item.description ?? '',
      logoUrl: item.logoUrl,
      instagramUrl: item.instagramUrl?.trim() ?? '',
      facebookUrl: item.facebookUrl?.trim() ?? '',
      websiteUrl: item.websiteUrl?.trim() ?? '',
      latitude: located ? lat : null,
      longitude: located ? lng : null,
      distanceMeters: item.distanceMeters,
      partnerId: item.partnerId,
      ratingAverage: item.ratingAverage?.toDouble(),
      ratingCount: item.ratingCount ?? 0,
    );
  }
}
