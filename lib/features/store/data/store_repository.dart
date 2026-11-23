import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../../points/data/points_redemption_key_store.dart';
import 'store_local_storage.dart';
import '../domain/store_models.dart';
export '../domain/store_models.dart';

class StoreRepository {
  bool lastCatalogFromCache = false;
  final JovxApi api;
  final SessionStore sessions;
  final StoreLocalStorage localCache;
  final PointsRedemptionKeyStore redemptionKeys;

  static List<StoreProduct>? _catalogCache;
  static DateTime? _catalogCachedAt;
  static Future<List<StoreProduct>>? _catalogInFlight;
  static const Duration _catalogTtl = Duration(minutes: 10);

  StoreRepository({
    JovxApi? api,
    SessionStore? sessions,
    StoreLocalStorage? localCache,
    PointsRedemptionKeyStore? redemptionKeys,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        localCache = localCache ?? StoreLocalStorage(),
        redemptionKeys = redemptionKeys ?? PointsRedemptionKeyStore();

  bool get catalogNeedsBackgroundRefresh {
    final cachedAt = _catalogCachedAt;
    if (cachedAt == null) return true;
    final age = DateTime.now().difference(cachedAt);
    return age.isNegative || age >= _catalogTtl;
  }

  Future<List<StoreProduct>> catalog({bool force = false}) async {
    final cached = _catalogCache;
    final cachedAt = _catalogCachedAt;
    if (!force &&
        cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _catalogTtl) {
      JovxPerformanceTelemetry.recordCacheHit('store.catalog.memory');
      lastCatalogFromCache = true;
      return cached;
    }
    if (_catalogInFlight != null) {
      JovxPerformanceTelemetry.recordCacheHit('store.catalog.in_flight');
      lastCatalogFromCache = false;
      return _catalogInFlight!;
    }

    if (!force) {
      final diskWatch = Stopwatch()..start();
      final disk = await localCache.loadCatalog();
      if (disk != null && disk.products.isNotEmpty) {
        _catalogCache = disk.products;
        _catalogCachedAt = disk.savedAt;
        JovxPerformanceTelemetry.recordCacheHit('store.catalog.disk');
        JovxPerformanceTelemetry.recordDuration(
          category: 'cache_read',
          name: 'store.catalog.disk',
          durationMs: diskWatch.elapsedMilliseconds,
          detail: 'products=${disk.products.length}',
        );
        lastCatalogFromCache = true;
        return disk.products;
      }
      JovxPerformanceTelemetry.recordCacheMiss('store.catalog.disk');
      JovxPerformanceTelemetry.recordDuration(
        category: 'cache_read',
        name: 'store.catalog.disk',
        durationMs: diskWatch.elapsedMilliseconds,
        outcome: 'miss',
      );
    }

    lastCatalogFromCache = false;
    final future = _loadCatalogFromNetwork();
    _catalogInFlight = future;
    try {
      final rows = await future;
      _catalogCache = rows;
      _catalogCachedAt = DateTime.now();
      return rows;
    } finally {
      if (identical(_catalogInFlight, future)) _catalogInFlight = null;
    }
  }

  Future<List<StoreProduct>> _loadCatalogFromNetwork() async {
    final data = await api.function(JovxEndpoints.storeCatalog, method: 'GET');
    final rows = (data['rows'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreProduct.fromJson(Map<String, dynamic>.from(e)))
        .where((p) =>
            p.id.isNotEmpty &&
            p.status == 'published' &&
            !p.rewardOnly)
        .toList();
    final persisted = await localCache.saveCatalog(rows);
    if (persisted) {
      JovxPerformanceTelemetry.recordCacheWrite('store.catalog.disk');
    } else {
      JovxPerformanceTelemetry.recordCacheError('store.catalog.disk');
    }
    return rows;
  }

  void invalidateCatalog() {
    _catalogCache = null;
    _catalogCachedAt = null;
  }

  Future<StoreExtras> extras() async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.storeMemberExtras,
      method: 'GET',
      session: session,
    );
    return StoreExtras.fromJson(data);
  }

  Future<Set<String>> toggleFavorite(String productCode) async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.storeMemberExtras,
      session: session,
      body: {'action': 'toggle_favorite', 'product_code': productCode},
    );
    return (data['favorites'] as List? ?? const [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  Future<List<StoreNotification>> markNotificationsRead() async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.storeMemberExtras,
      session: session,
      body: {'action': 'mark_notifications_read'},
    );
    return (data['notifications'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreNotification.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> redeemPoints(
    String productCode, {
    int qty = 1,
  }) async {
    final session = await _requireMember();
    final normalizedQty = qty.clamp(1, 20).toInt();
    final identity = redemptionKeys.requireIdentity();
    final key = await redemptionKeys.acquire(
      identity: identity,
      productCode: productCode,
      qty: normalizedQty,
    );
    Future<Map<String, dynamic>> send() => api.function(
          JovxEndpoints.storeMemberExtras,
          session: session,
          body: {
            'action': 'redeem_points',
            'product_code': productCode,
            'qty': normalizedQty,
            'idempotency_key': key,
          },
        );
    try {
      final result = await send();
      await redemptionKeys.complete(
        identity: identity,
        requestKey: key,
        productCode: productCode,
        qty: normalizedQty,
      );
      return result;
    } on JovxApiException catch (error) {
      if (error.code != 'NETWORK_TIMEOUT' && error.code != 'NETWORK_ERROR') {
        rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final result = await send();
      await redemptionKeys.complete(
        identity: identity,
        requestKey: key,
        productCode: productCode,
        qty: normalizedQty,
      );
      return result;
    }
  }

  Future<List<StoreOrder>> orders() => ordersPage();

  Future<List<StoreOrder>> ordersPage({int offset = 0, int weekOffset = 0}) async {
    final session = await _requireMember();
    final data = await api.rpc(
      'member_store_orders_weekly_v1',
      session: session,
      body: {'p_offset': offset, 'p_week_offset': weekOffset},
    );

    return (data['rows'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (e) => StoreOrder.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  Future<StoreOrder?> orderById(String id) async {
    final session = await _requireMember();
    final data = await api.rpc('member_store_order_detail_v1', session: session, body: {'p_order_id': id});
    final row = data['order'];
    return row is Map ? StoreOrder.fromJson(Map<String, dynamic>.from(row)) : null;
  }

  Future<StoreOrder> createOrder({
    required Map<String, int> cart,
    required Map<String, String> delivery,
    required StoreAddress address,
    required String paymentMethod,
    required String idempotencyKey,
  }) async {
    final session = await _requireMember();

    final data = await api.rpc(
      'member_store_create_order_v2',
      session: session,
      body: {
        'p_items': cart.entries
            .map(
              (e) => {
                'product_code': e.key,
                'qty': e.value,
              },
            )
            .toList(),
        'p_delivery': delivery,
        'p_address': address.toJson(),
        'p_payment_method': paymentMethod,
        'p_idempotency_key': idempotencyKey,
      },
    );

    final raw = Map<String, dynamic>.from(
      data['order'] as Map? ?? const {},
    );

    if (raw.isEmpty) {
      throw JovxApiException(
        'STORE_ORDER_RESPONSE_INVALID',
      );
    }

    return StoreOrder.fromJson(raw);
  }

  Future<void> cancelOrder(String orderId) async {
    final session = await _requireMember();

    await api.rpc(
      'member_store_cancel_order_v2',
      session: session,
      body: {
        'p_order_id': orderId,
      },
    );
  }

  Future<int?> recordProductView(String productCode, String sessionId) async {
    try {
      final session = await sessions.readMember();
      final result = await api.function(JovxEndpoints.storeEvents, session: session,
        body: {'event_type': 'product_view', 'product_code': productCode, 'session_id': sessionId});
      return int.tryParse('${result['view_count']}');
    } catch (_) {
      return null; // No invented increment when the server did not acknowledge.
    }
  }

  Future<void> trackEvent(
    String eventType, {
    String productCode = '',
    String sessionId = '',
    Map<String, dynamic> metadata = const {},
  }) async {
    try {
      final session = await sessions.readMember();
      await api.function(
        JovxEndpoints.storeEvents,
        session: session,
        body: {
          'event_type': eventType,
          if (productCode.isNotEmpty) 'product_code': productCode,
          if (sessionId.isNotEmpty) 'session_id': sessionId,
          'metadata': metadata,
        },
      );
    } catch (_) {
      // Analytics must never block shopping.
    }
  }

  Future<StoredSession> _requireMember() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }
}
