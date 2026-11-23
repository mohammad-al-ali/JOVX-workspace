import 'dart:async';
import 'dart:math';

import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/member_session_identity.dart';
import '../../../core/storage/session_store.dart';
import '../domain/ad_models.dart';
import 'ads_cache_state.dart';

typedef _AdsContext = ({StoredSession session, AdsCacheScope scope});

class AdsRepository {
  static final AdsCacheState _cache = AdsCacheState();
  static const Duration _decisionCacheTtl = Duration(minutes: 10);

  final JovxApi api;
  final SessionStore sessions;
  final Random _random = Random.secure();

  AdsRepository({JovxApi? api, SessionStore? sessions})
      : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore();

  String _cacheKey(String placement, String city, String category) =>
      '${placement.trim()}|${city.trim().toLowerCase()}|${category.trim().toLowerCase()}';

  Future<_AdsContext?> _context() async {
    final session = await sessions.readMember();
    if (session == null) {
      _cache.clear();
      return null;
    }
    // Unverified claims are used only for cache isolation, never authorization.
    final identity = memberCacheIdentity(session.accessToken);
    final manager = SessionManager.instance;
    if (identity == null || manager.memberIdentity != identity) {
      return null;
    }
    final scope = (
      identity: identity,
      epoch: manager.memberIdentityEpoch,
    );
    _cache.activate(scope);
    return _cache.isCurrent(scope) ? (session: session, scope: scope) : null;
  }

  Future<_AdsContext> _requireContext() async {
    final context = await _context();
    if (context == null) throw JovxApiException('MEMBER_SESSION_REQUIRED');
    return context;
  }

  void _ensureCurrent(AdsCacheScope scope) {
    if (!_cache.isCurrent(scope)) {
      throw JovxApiException('MEMBER_SESSION_CHANGED');
    }
  }

  String _eventId(String decisionId, String eventType) =>
      '$decisionId:$eventType:${DateTime.now().microsecondsSinceEpoch}:${_random.nextInt(1 << 31)}';

  Future<Map<String, dynamic>> _memberFunction(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    final context = await _requireContext();
    final data = await api.function(
      endpoint,
      session: context.session,
      body: body,
    );
    _ensureCurrent(context.scope);
    return data;
  }

  Future<JovxAd?> decide({
    required String placement,
    String city = '',
    String category = '',
    bool force = false,
  }) async {
    final context = await _context();
    if (context == null) return null;
    final cacheKey = _cacheKey(placement, city, category);
    final cached = _cache.decisions[cacheKey];
    if (!force &&
        cached != null &&
        DateTime.now().difference(cached.cachedAt) < _decisionCacheTtl) {
      return cached.ad;
    }
    final data = await api.function(
      JovxEndpoints.jovxAds,
      method: 'GET',
      session: context.session,
      query: {
        'placement': placement,
        'session_id': '${DateTime.now().millisecondsSinceEpoch}-${_random.nextInt(1 << 31)}',
        if (city.trim().isNotEmpty) 'city': city.trim(),
        if (category.trim().isNotEmpty) 'category': category.trim(),
      },
    );
    if (!_cache.isCurrent(context.scope)) return null;
    final raw = data['ad'];
    if (raw is! Map) {
      _cache.decisions.remove(cacheKey);
      return null;
    }
    final ad = JovxAd.fromJson(Map<String, dynamic>.from(raw));
    _cache.putDecision(cacheKey, ad, context.scope);
    return ad;
  }

  void invalidate({
    required String placement,
    String city = '',
    String category = '',
  }) {
    final manager = SessionManager.instance;
    final identity = manager.memberIdentity;
    if (identity == null) {
      _cache.clear();
      return;
    }
    final scope = (identity: identity, epoch: manager.memberIdentityEpoch);
    _cache.activate(scope);
    final cacheKey = _cacheKey(placement, city, category);
    _cache.decisions.remove(cacheKey);
    _cache.carousels.remove(cacheKey);
  }

  Future<void> track(JovxAd ad, String eventType) async {
    final context = await _context();
    if (context == null || ad.decisionId.isEmpty) return;
    if (eventType != 'impression') {
      await api.function(
        JovxEndpoints.jovxAds,
        session: context.session,
        body: {
          'decision_id': ad.decisionId,
          'event_id': _eventId(ad.decisionId, eventType),
          'event_type': eventType,
        },
      );
      _ensureCurrent(context.scope);
      return;
    }

    final key = ad.decisionId;
    if (_cache.acknowledgedImpressions.contains(key)) return;
    final running = _cache.inFlightImpressions[key];
    if (running != null) return running;
    final eventId = _cache.pendingImpressions[key] ??
        _eventId(ad.decisionId, eventType);
    _cache.rememberPending(key, eventId);

    final future = _sendImpression(context, ad.decisionId, eventId);
    _cache.inFlightImpressions[key] = future;
    return future;
  }

  Future<void> _sendImpression(
    _AdsContext context,
    String decisionId,
    String eventId,
  ) async {
    try {
      await api.function(
        JovxEndpoints.jovxAds,
        session: context.session,
        body: {
          'decision_id': decisionId,
          'event_id': eventId,
          'event_type': 'impression',
        },
      );
      _ensureCurrent(context.scope);
      _cache.acknowledgeImpression(decisionId, context.scope);
    } finally {
      if (_cache.isCurrent(context.scope)) {
        _cache.inFlightImpressions.remove(decisionId);
      }
    }
  }

  Future<AdOfferRequest> requestOffer(JovxAd ad) async {
    if (ad.decisionId.isEmpty) {
      throw JovxApiException('MEMBER_SESSION_REQUIRED');
    }
    final data = await _memberFunction(
      JovxEndpoints.jovxAdOffer,
      body: {'decision_id': ad.decisionId},
    );
    final raw = data['request'];
    if (raw is! Map) {
      throw JovxApiException('OFFER_REQUEST_INVALID_RESPONSE');
    }
    return AdOfferRequest.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<List<JovxAd>> decideMany({
    required String placement,
    String city = '',
    String category = '',
    int limit = 5,
    bool force = false,
  }) async {
    final context = await _context();
    if (context == null) return const <JovxAd>[];
    final cacheKey = _cacheKey(placement, city, category);
    final requested = limit.clamp(1, 5).toInt();
    final cached = _cache.carousels[cacheKey];
    if (!force &&
        cached != null &&
        cached.ads.length >= requested &&
        DateTime.now().difference(cached.cachedAt) < _decisionCacheTtl) {
      return cached.ads.take(requested).toList(growable: false);
    }
    final data = await api.function(
      JovxEndpoints.jovxAds,
      method: 'GET',
      session: context.session,
      query: {
        'placement': placement,
        'limit': '$requested',
        'session_id': '${DateTime.now().millisecondsSinceEpoch}-${_random.nextInt(1 << 31)}',
        if (city.trim().isNotEmpty) 'city': city.trim(),
        if (category.trim().isNotEmpty) 'category': category.trim(),
      },
    );
    if (!_cache.isCurrent(context.scope)) return const <JovxAd>[];
    final raw = data['ads'];
    List<JovxAd> result;
    if (raw is List) {
      result = raw
          .whereType<Map>()
          .map((e) => JovxAd.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      final single = data['ad'];
      result = single is Map
          ? [JovxAd.fromJson(Map<String, dynamic>.from(single))]
          : const <JovxAd>[];
    }
    if (result.isEmpty) {
      _cache.carousels.remove(cacheKey);
    } else {
      _cache.putCarousel(cacheKey, result, context.scope);
    }
    return result;
  }

  Future<List<JovxAd>> rewardedAds({bool force = true}) async {
    final ads = await decideMany(
      placement: 'rewarded_watch',
      limit: 5,
      force: force,
    );
    return ads.where((ad) => ad.isRewardedVideo).toList(growable: false);
  }

  Future<RewardedAdStart> startRewarded(JovxAd ad) async {
    if (ad.decisionId.isEmpty) {
      throw JovxApiException('MEMBER_SESSION_REQUIRED');
    }
    final data = await _memberFunction(
      JovxEndpoints.jovxAds,
      body: {
        'action': 'rewarded_start',
        'decision_id': ad.decisionId,
      },
    );
    return RewardedAdStart.fromJson(data);
  }

  Future<void> progressRewarded(String viewId, int positionSeconds) async {
    if (viewId.trim().isEmpty) {
      throw JovxApiException('MEMBER_SESSION_REQUIRED');
    }
    await _memberFunction(
      JovxEndpoints.jovxAds,
      body: {
        'action': 'rewarded_progress',
        'view_id': viewId.trim(),
        'position_seconds': positionSeconds.clamp(0, 3600),
      },
    );
  }

  Future<RewardedAdCompletion> completeRewarded(String viewId) async {
    if (viewId.trim().isEmpty) {
      throw JovxApiException('MEMBER_SESSION_REQUIRED');
    }
    final data = await _memberFunction(
      JovxEndpoints.jovxAds,
      body: {
        'action': 'rewarded_complete',
        'view_id': viewId.trim(),
      },
    );
    final awarded = data['points_awarded'];
    if (data['ok'] != true || data['balance'] is! num ||
        awarded is! num || awarded <= 0) {
      throw JovxApiException('REWARDED_RESPONSE_INVALID');
    }
    return RewardedAdCompletion.fromJson(data);
  }
}
