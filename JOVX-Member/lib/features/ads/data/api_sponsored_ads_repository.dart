import 'dart:math';

import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_providers.dart';
import '../domain/sponsored_ads.dart';

/// [SponsoredAdsRepository] on `GET /public/ads` (the points place on
/// `GET /member/ads/points`) and `POST /public/ads/events`.
final class ApiSponsoredAdsRepository implements SponsoredAdsRepository {
  const ApiSponsoredAdsRepository({JovxApi? api, String? baseUrl})
    : _injectedApi = api,
      _baseUrl = baseUrl;

  final JovxApi? _injectedApi;
  final String? _baseUrl;

  JovxApi get _api => _injectedApi ?? appContainer.read(jovxApiProvider);

  @override
  Future<List<SponsoredAd>> ads(AdSlot slot) async {
    try {
      // The points place depends on who is signed in, so it is a member route.
      final answer = slot == AdSlot.pointsTop
          ? await _api.memberAdsController.memberPointsAds()
          : await _api.publicAdsController.publicAds(
              placement: PublicAdsPlacement.fromJson(slot.wire),
            );
      return [
        for (final item in answer.items)
          if (item.imageUrl.trim().isNotEmpty) _ad(item, slot),
      ];
    } on Object {
      // An older server, a switched-off network or a bad answer: no ads.
      return const [];
    }
  }

  @override
  Future<void> record(SponsoredAd ad, AdEventKind kind) async {
    try {
      await _api.publicAdsController.recordAdEvent(
        body: AdEventRequest(
          eventId: _uuid(),
          campaignId: ad.id,
          placement: AdEventRequestPlacement.fromJson(ad.slot.wire),
          type: AdEventRequestType.fromJson(
            kind == AdEventKind.view ? 'VIEW' : 'CLICK',
          ),
        ),
      );
    } on Object {
      // Counting is indicative; a lost event is acceptable.
    }
  }

  SponsoredAd _ad(PublicAd item, AdSlot slot) => SponsoredAd(
    id: item.id,
    slot: slot,
    title: item.title,
    subtitle: item.subtitle ?? '',
    imageUrl: _absolute(item.imageUrl),
    destination: switch (item.destinationType.toJson()) {
      'PARTNER' => AdDestination.partner,
      'PRODUCT' => AdDestination.product,
      _ => AdDestination.none,
    },
    destinationId: item.destinationId ?? '',
    storeId: item.storeId ?? '',
  );

  /// Local image storage answers a path on the API server.
  String _absolute(String url) {
    final value = url.trim();
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final base = _baseUrl ?? ApiConfig.baseUrl;
    return value.startsWith('/') ? '$base$value' : '$base/$value';
  }

  static final _random = Random.secure();

  /// A random (version 4) UUID; the server counts each event id once.
  static String _uuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
