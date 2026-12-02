import '../../../core/storage/member_snapshot_cache.dart';
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/home_swr_cache.dart';
import '../../../core/storage/session_store.dart';
import '../domain/points_models.dart';
import 'points_redemption_key_store.dart';

class PointsRepository {
  static final _snapshotCache = MemberSnapshotCache<PointsSnapshot>();
  PointsSnapshot? get cachedSnapshot => _snapshotCache.snapshot;
  static const _cacheKey = 'points_economy_v2';
  final JovxApi api;
  final SessionStore sessions;
  final HomeSwrCache homeCache;
  final PointsRedemptionKeyStore redemptionKeys;
  final spring.JovxApi? _springApi;

  PointsRepository({
    JovxApi? api,
    spring.JovxApi? springApi,
    SessionStore? sessions,
    HomeSwrCache? homeCache,
    PointsRedemptionKeyStore? redemptionKeys,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        homeCache = homeCache ?? HomeSwrCache(),
        redemptionKeys = redemptionKeys ?? PointsRedemptionKeyStore(),
        _springApi = springApi;

  /// The member's current points balance from the Spring API
  /// (`GET /member/points`). The history and missions below are not migrated.
  Future<int> balance() async {
    if (await sessions.readMember() == null) {
      throw JovxApiException('AUTH_REQUIRED');
    }
    final spring.JovxApi client =
        _springApi ?? appContainer.read(jovxApiProvider);
    try {
      return (await client.pointsController.balance()).balance ?? 0;
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  Future<PointsSnapshot> load() async {
    if (await sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    return _snapshotCache.refresh(_fetchSnapshot);
  }

  Future<PointsSnapshot> _fetchSnapshot() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');

    final data = await api.function(
      JovxEndpoints.memberPoints,
      method: 'GET',
      session: session,
      query: const {'page_size': '50'},
    );

    unawaited(
      homeCache.write(
        _cacheKey,
        _homePointsPayload(data),
        session: session,
      ),
    );
    return PointsSnapshot.fromJson(data);
  }

  Future<PointsSnapshot> loadHistory({
    String filter = 'all',
    Map<String, dynamic>? cursor,
  }) async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final data = await api.function(
      JovxEndpoints.memberPoints, method: 'GET', session: session,
      query: {'page_size': '50', 'filter': filter, if (cursor != null) 'cursor': jsonEncode(cursor)},
    );
    return PointsSnapshot.fromJson(data);
  }

  Future<PointsSnapshot?> loadCached() async {
    final session = await sessions.readMember();
    if (session == null) return null;
    final data = await homeCache.read(
      _cacheKey,
      session: session,
      retention: const Duration(days: 2),
    );
    if (data is! Map) return null;
    try {
      return PointsSnapshot.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {
      return null;
    }
  }

  Future<List<PointsMission>> loadMissions() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');

    final data = await api.function(
      JovxEndpoints.memberPointsMissions,
      method: 'GET',
      session: session,
    );

    final rows = (data['missions'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    unawaited(homeCache.write('missions', rows, session: session));
    return rows.map(PointsMission.fromJson).toList();
  }

  Future<List<PointsMission>> loadMissionsCached() async {
    final session = await sessions.readMember();
    if (session == null) return const [];
    final data = await homeCache.read(
      'missions',
      session: session,
      retention: const Duration(days: 2),
    );
    if (data is! List) return const [];
    try {
      return data
          .whereType<Map>()
          .map((e) => PointsMission.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<int> claimDaily() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');

    final data = await api.function(
      JovxEndpoints.memberPoints,
      method: 'POST',
      session: session,
      body: const {'action': 'claim_daily'},
    );

    return (data['awarded'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, dynamic>> redeemStoreProduct({
    required String productCode,
    int qty = 1,
  }) async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');

    final normalizedQty = qty.clamp(1, 20).toInt();
    final identity = redemptionKeys.requireIdentity();
    final key = await redemptionKeys.acquire(
      identity: identity,
      productCode: productCode,
      qty: normalizedQty,
    );
    Future<Map<String, dynamic>> send() => api.function(
          JovxEndpoints.memberPoints,
          method: 'POST',
          session: session,
          body: {
            'action': 'redeem_store_product',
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

  Map<String, dynamic> _homePointsPayload(Map<String, dynamic> data) {
    // Persist only what Home paints. Ledger rows, rewards and member identity
    // remain network-only and are never copied into SharedPreferences.
    return {
      'balance': data['balance'],
      'balance_value_syp': data['balance_value_syp'],
      'available_balance': data['available_balance'],
      'frozen_balance': data['frozen_balance'],
      'redemption_enabled': data['redemption_enabled'],
      'membership_active': data['membership_active'],
      'wallet_status': data['wallet_status'],
      'membership_expires_at': data['membership_expires_at'],
      'economy': data['economy'],
      'wallet_shared': data['wallet_shared'],
      'membership_kind': data['membership_kind'],
    };
  }

}

String pointsErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
    case 'MEMBERSHIP_NOT_FOUND':
      return 'لا توجد عضوية فعالة مرتبطة بهذا الحساب.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول التحديث مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.';
    case 'MEMBER_POINTS_FROZEN':
      return 'نقاطك محفوظة، لكن استخدامها مجمّد حتى إعادة تفعيل الحساب أو تجديد العضوية.';
    case 'POINTS_INSUFFICIENT':
      return 'رصيد النقاط غير كافٍ لهذه المكافأة.';
    case 'POINTS_REDEMPTION_DISABLED':
      return 'الاستبدال متوقف مؤقتًا. حدّث الصفحة لمعرفة الحالة الحالية.';
    case 'FAMILY_POINTS_REDEMPTION_PRIMARY_ONLY':
      return 'الاستبدال لصاحب العضوية الأساسية فقط.';
    case 'STORE_OUT_OF_STOCK':
      return 'نفدت هذه المكافأة حالياً.';
    case 'STORE_PRODUCT_UNAVAILABLE':
      return 'هذه المكافأة لم تعد متاحة.';
    case 'MEMBERSHIP_NOT_ACTIVE':
      return 'عضويتك غير فعّالة. جدّدها لتستخدم نقاطك.';
    case 'POINTS_LOAD_FAILED':
      return 'تعذر تحميل تفاصيل النقاط حالياً.';
    case 'POINTS_IDEMPOTENCY_INVALID':
    case 'POINTS_IDEMPOTENCY_CONFLICT':
      return 'تعذر تثبيت طلب الاستبدال بأمان. حدّث الصفحة وحاول مرة أخرى.';
    case 'POINTS_IDEMPOTENCY_STORAGE_UNAVAILABLE':
      return 'تعذر تجهيز طلب استبدال آمن على هذا الجهاز. أعد فتح التطبيق وحاول مجددًا.';
    case 'POINTS_IDEMPOTENCY_CLEANUP_PENDING':
      return 'قد يكون الاستبدال تم بالفعل. أعد المحاولة للتحقق من نفس الطلب دون خصم جديد.';
    default:
      return 'تعذر تحميل النقاط والمكافآت.';
  }
}
