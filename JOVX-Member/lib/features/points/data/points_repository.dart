import '../../../core/storage/member_snapshot_cache.dart';
import 'dart:async';

import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/home_swr_cache.dart';
import '../../../core/storage/session_store.dart';
import '../domain/points_models.dart';
import 'points_spring_mapper.dart';

class PointsRepository {
  static final _snapshotCache = MemberSnapshotCache<PointsSnapshot>();
  PointsSnapshot? get cachedSnapshot => _snapshotCache.snapshot;
  static const _cacheKey = 'points_economy_v2';
  final JovxApi api;
  final SessionStore sessions;
  final HomeSwrCache homeCache;
  final spring.JovxApi? _springApi;

  PointsRepository({
    JovxApi? api,
    spring.JovxApi? springApi,
    SessionStore? sessions,
    HomeSwrCache? homeCache,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        homeCache = homeCache ?? HomeSwrCache(),
        _springApi = springApi;

  /// The member's current points balance from the Spring API
  /// (`GET /member/points`).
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

  /// Balance and the first page of the ledger, both from the Spring API.
  /// Rewards, redemption and missions have no Spring source yet.
  Future<PointsSnapshot> load() async {
    if (await sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    return _snapshotCache.refresh(_fetchSnapshot);
  }

  /// Only the balance (`GET /member/points`), no ledger request and no cache:
  /// a family member's page. He has no ledger of his own (the points are the
  /// holder's) and the server refuses his history.
  Future<PointsSnapshot> loadBalanceOnly() async {
    if (await sessions.readMember() == null) {
      throw JovxApiException('AUTH_REQUIRED');
    }
    final spring.JovxApi client =
        _springApi ?? appContainer.read(jovxApiProvider);
    try {
      final balance = await client.pointsController.balance();
      return PointsSnapshot.fromJson(
        pointsSnapshotJson(balance: balance, page: const [], offset: 0),
      );
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  Future<PointsSnapshot> _fetchSnapshot() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final spring.JovxApi client =
        _springApi ?? appContainer.read(jovxApiProvider);
    try {
      final results = await Future.wait([
        client.pointsController.balance(),
        _historyPage(client, 0),
      ]);
      final data = pointsSnapshotJson(
        balance: results[0] as spring.Balance,
        page: results[1] as List<spring.HistoryEntry>,
        offset: 0,
      );
      unawaited(
        homeCache.write(
          _cacheKey,
          _homePointsPayload(data),
          session: session,
        ),
      );
      return PointsSnapshot.fromJson(data);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  /// A page of the ledger from the Spring API (`GET /member/points/history`),
  /// newest first. The server has no source filter: [filter] is applied by the
  /// screen to the rows it already holds. [cursor] carries the next `offset`.
  Future<PointsSnapshot> loadHistory({
    String filter = 'all',
    Map<String, dynamic>? cursor,
  }) async {
    if (await sessions.readMember() == null) {
      throw JovxApiException('AUTH_REQUIRED');
    }
    final spring.JovxApi client =
        _springApi ?? appContainer.read(jovxApiProvider);
    final offset = (cursor?['offset'] as num?)?.toInt() ?? 0;
    try {
      final page = await _historyPage(client, offset);
      return PointsSnapshot.fromJson(
        pointsSnapshotJson(page: page, offset: offset),
      );
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  /// One more row than a page is asked for, to know whether a next page
  /// exists. A family account has no ledger of its own (the history is the
  /// card holder's): the server answers 403 and the page is empty.
  Future<List<spring.HistoryEntry>> _historyPage(
    spring.JovxApi client,
    int offset,
  ) async {
    try {
      return await client.pointsController.history1(
        offset: offset,
        limit: pointsHistoryPageSize + 1,
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 403) return const [];
      rethrow;
    }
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

  Map<String, dynamic> _homePointsPayload(Map<String, dynamic> data) {
    // Persist only what Home paints. Ledger rows, rewards and member identity
    // remain network-only and are never copied into SharedPreferences.
    return {
      'balance': data['balance'],
      'balance_value_syp': data['balance_value_syp'],
      'available_balance': data['available_balance'],
      'frozen_balance': data['frozen_balance'],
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
    case 'MEMBERSHIP_NOT_ACTIVE':
      return 'عضويتك غير فعّالة. جدّدها لتستخدم نقاطك.';
    case 'POINTS_LOAD_FAILED':
      return 'تعذر تحميل تفاصيل النقاط حالياً.';
    default:
      return 'تعذر تحميل النقاط والمكافآت.';
  }
}
