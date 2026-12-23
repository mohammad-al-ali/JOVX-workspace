import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/jovx_config.dart';
import '../storage/member_session_identity.dart';
import '../storage/session_store.dart';
import 'jovx_http_clients.dart';

enum JovxSessionRole { member, partner, courier }

class JovxApiException implements Exception {
  final String code;
  final int? status;
  final Map<String, dynamic> data;
  JovxApiException(this.code, {this.status, this.data = const {}});

  @override
  String toString() => 'JovxApiException($code, status: $status)';
}


class JovxNetworkTrace {
  final String kind;
  final String target;
  final int? status;
  final int durationMs;
  final DateTime at;
  final String errorCode;

  const JovxNetworkTrace({
    required this.kind,
    required this.target,
    required this.status,
    required this.durationMs,
    required this.at,
    this.errorCode = '',
  });

  bool get success =>
      errorCode.isEmpty &&
      status != null &&
      status! >= 200 &&
      status! < 300;
}

class JovxNetworkTelemetry {
  static const int _maxRows = 40;
  static final List<JovxNetworkTrace> _rows =
      <JovxNetworkTrace>[];
  static final ValueNotifier<int> revision =
      ValueNotifier<int>(0);

  static List<JovxNetworkTrace> get recent =>
      List<JovxNetworkTrace>.unmodifiable(_rows);

  static void record({
    required String kind,
    required String target,
    required int durationMs,
    int? status,
    String errorCode = '',
  }) {
    _rows.insert(
      0,
      JovxNetworkTrace(
        kind: kind,
        target: target,
        status: status,
        durationMs: durationMs,
        at: DateTime.now(),
        errorCode: errorCode,
      ),
    );

    if (_rows.length > _maxRows) {
      _rows.removeRange(_maxRows, _rows.length);
    }

    revision.value += 1;

    if (kProfileMode) {
      final result = errorCode.isEmpty ? (status?.toString() ?? 'no_status') : errorCode;
      debugPrint('[JOVX NET] $kind $target $result ${durationMs}ms');
    }
  }

  static void clear() {
    _rows.clear();
    revision.value += 1;
  }
}

class JovxApi {
  final http.Client _client;
  final SessionStore _sessions;
  final Duration requestTimeout;

  static Future<StoredSession>? _memberRefreshInFlight;
  static Future<StoredSession>? _partnerRefreshInFlight;
  static Future<StoredSession>? _courierRefreshInFlight;

  JovxApi({
    http.Client? client,
    SessionStore? sessions,
    this.requestTimeout = const Duration(seconds: 15),
  })  : _client = client ?? JovxHttpClients.api,
        _sessions = sessions ?? SessionStore();

  /// The member session is issued by the Spring API since the auth migration.
  /// Its tokens are never sent to Supabase, and a Supabase answer never signs
  /// the member out: a member feature that still lives here fails until it is
  /// migrated (docs/migration-map.md).
  ///
  /// The partner session is a Spring session too since the partner sign-in moved
  /// (a legacy partner session, left by an older build, still goes to Supabase):
  /// a Spring partner session is refused here the same way.
  static void _refuseMemberSession(JovxSessionRole role, [StoredSession? session]) {
    if (role == JovxSessionRole.member ||
        (role == JovxSessionRole.partner && session != null && isSpringSession(session))) {
      throw JovxApiException('FEATURE_NOT_MIGRATED');
    }
  }

  Future<Map<String, dynamic>> function(
    String slug, {
    String method = 'POST',
    Map<String, dynamic>? body,
    StoredSession? session,
    JovxSessionRole sessionRole = JovxSessionRole.member,
    Map<String, String>? query,
    bool retry401 = true,
  }) async {
    if (session != null) _refuseMemberSession(sessionRole, session);
    final base = Uri.parse('${JovxConfig.supabaseUrl}/functions/v1/$slug');
    final uri = query == null ? base : base.replace(queryParameters: query);
    final headers = <String, String>{
      'apikey': JovxConfig.supabaseAnonKey,
      'Content-Type': 'application/json',
      if (session != null) 'Authorization': 'Bearer ${session.accessToken}',
    };

    final stopwatch = Stopwatch()..start();
    http.Response response;
    try {
      response = await _send(
        uri,
        method: method,
        headers: headers,
        body: body,
      );
      JovxNetworkTelemetry.record(
        kind: 'FUNCTION',
        target: slug,
        status: response.statusCode,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      if (kDebugMode) {
        debugPrint(
          '[JOVX NET] ${method.toUpperCase()} $slug '
          '${response.statusCode} ${stopwatch.elapsedMilliseconds}ms',
        );
      }
    } on JovxApiException catch (e) {
      JovxNetworkTelemetry.record(
        kind: 'FUNCTION',
        target: slug,
        durationMs: stopwatch.elapsedMilliseconds,
        errorCode: e.code,
      );
      if (kDebugMode) {
        debugPrint(
          '[JOVX NET] ${method.toUpperCase()} $slug '
          '${e.code} ${stopwatch.elapsedMilliseconds}ms',
        );
      }
      rethrow;
    }

    final data = _decode(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    if (response.statusCode == 401 && retry401 && session != null) {
      try {
        final refreshed = await refresh(session, role: sessionRole);
        return await function(
          slug,
          method: method,
          body: body,
          session: refreshed,
          sessionRole: sessionRole,
          query: query,
          retry401: false,
        );
      } on JovxApiException catch (error) {
        if (error.code == 'SESSION_REFRESH_FAILED') {
          if (sessionRole == JovxSessionRole.partner) {
            await _sessions.clearPartner();
          } else if (sessionRole == JovxSessionRole.courier) {
            await _sessions.clearCourier();
          } else {
            await _sessions.clearMember();
          }
        }
        rethrow;
      }
    }

    throw JovxApiException(
      (data['error'] ?? data['code'] ?? 'HTTP_${response.statusCode}').toString(),
      status: response.statusCode,
      data: data,
    );
  }


  Future<Map<String, dynamic>> rpc(
    String name, {
    Map<String, dynamic>? body,
    required StoredSession session,
    JovxSessionRole sessionRole = JovxSessionRole.member,
    bool retry401 = true,
  }) async {
    _refuseMemberSession(sessionRole, session);
    final uri = Uri.parse(
      '${JovxConfig.supabaseUrl}/rest/v1/rpc/$name',
    );
    final headers = <String, String>{
      'apikey': JovxConfig.supabaseAnonKey,
      'Authorization': 'Bearer ${session.accessToken}',
      'Content-Type': 'application/json',
    };

    final stopwatch = Stopwatch()..start();
    http.Response response;

    try {
      response = await _send(
        uri,
        method: 'POST',
        headers: headers,
        body: body,
      );

      JovxNetworkTelemetry.record(
        kind: 'RPC',
        target: name,
        status: response.statusCode,
        durationMs: stopwatch.elapsedMilliseconds,
      );

      if (kDebugMode) {
        debugPrint(
          '[JOVX NET] RPC $name '
          '${response.statusCode} ${stopwatch.elapsedMilliseconds}ms',
        );
      }
    } on JovxApiException catch (e) {
      JovxNetworkTelemetry.record(
        kind: 'RPC',
        target: name,
        durationMs: stopwatch.elapsedMilliseconds,
        errorCode: e.code,
      );
      if (kDebugMode) {
        debugPrint(
          '[JOVX NET] RPC $name '
          '${e.code} ${stopwatch.elapsedMilliseconds}ms',
        );
      }
      rethrow;
    }

    final data = _decode(response.body);

    if (response.statusCode >= 200 &&
        response.statusCode < 300) {
      return data;
    }

    if (response.statusCode == 401 && retry401) {
      try {
        final refreshed = await refresh(
          session,
          role: sessionRole,
        );
        return await rpc(
          name,
          body: body,
          session: refreshed,
          sessionRole: sessionRole,
          retry401: false,
        );
      } on JovxApiException catch (error) {
        if (error.code == 'SESSION_REFRESH_FAILED') {
          if (sessionRole == JovxSessionRole.partner) {
            await _sessions.clearPartner();
          } else if (sessionRole == JovxSessionRole.courier) {
            await _sessions.clearCourier();
          } else {
            await _sessions.clearMember();
          }
        }
        rethrow;
      }
    }

    throw JovxApiException(
      _rpcErrorCode(data, response.statusCode),
      status: response.statusCode,
      data: data,
    );
  }

  String _rpcErrorCode(
    Map<String, dynamic> data,
    int status,
  ) {
    final message = (data['message'] ?? '').toString().trim();
    final match = RegExp(
      r'(JOVX_[A-Z0-9_]+(?::[A-Za-z0-9._-]+)?)',
    ).firstMatch(message);

    if (match != null) {
      return match.group(1)!;
    }

    return (data['error'] ??
            data['code'] ??
            'HTTP_$status')
        .toString();
  }

  Future<http.Response> _send(
    Uri uri, {
    required String method,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) async {
    try {
      final encoded = jsonEncode(body ?? const <String, dynamic>{});
      final Future<http.Response> request;
      switch (method.toUpperCase()) {
        case 'GET':
          request = _client.get(uri, headers: headers);
          break;
        case 'DELETE':
          request = _client.delete(uri, headers: headers, body: encoded);
          break;
        case 'PATCH':
          request = _client.patch(uri, headers: headers, body: encoded);
          break;
        default:
          request = _client.post(uri, headers: headers, body: encoded);
      }
      return await request.timeout(requestTimeout);
    } on TimeoutException {
      throw JovxApiException('NETWORK_TIMEOUT');
    } on http.ClientException catch (e) {
      throw JovxApiException('NETWORK_ERROR', data: {'message': e.message});
    }
  }

  Future<StoredSession> refresh(
    StoredSession current, {
    JovxSessionRole role = JovxSessionRole.member,
  }) async {
    _refuseMemberSession(role, current);
    final inFlight = role == JovxSessionRole.partner
        ? _partnerRefreshInFlight
        : role == JovxSessionRole.courier
            ? _courierRefreshInFlight
            : _memberRefreshInFlight;
    if (inFlight != null) return inFlight;

    final future = _refreshNow(current, role: role);
    if (role == JovxSessionRole.partner) {
      _partnerRefreshInFlight = future;
    } else if (role == JovxSessionRole.courier) {
      _courierRefreshInFlight = future;
    } else {
      _memberRefreshInFlight = future;
    }

    try {
      return await future;
    } finally {
      if (role == JovxSessionRole.partner) {
        if (identical(_partnerRefreshInFlight, future)) _partnerRefreshInFlight = null;
      } else if (role == JovxSessionRole.courier) {
        if (identical(_courierRefreshInFlight, future)) _courierRefreshInFlight = null;
      } else {
        if (identical(_memberRefreshInFlight, future)) _memberRefreshInFlight = null;
      }
    }
  }

  Future<StoredSession> _refreshNow(
    StoredSession current, {
    required JovxSessionRole role,
  }) async {
    // Capture the identity epoch before the network call. If the user logs
    // out while refresh is in flight, SessionStore will reject the stale
    // write instead of resurrecting the old session.
    final sessionGeneration = role == JovxSessionRole.partner
        ? _sessions.partnerGeneration
        : role == JovxSessionRole.courier
            ? _sessions.courierGeneration
            : _sessions.memberGeneration;

    final stopwatch = Stopwatch()..start();
    final uri = Uri.parse(
      '${JovxConfig.supabaseUrl}/auth/v1/token?grant_type=refresh_token',
    );

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'apikey': JovxConfig.supabaseAnonKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refresh_token': current.refreshToken}),
          )
          .timeout(requestTimeout);
    } on TimeoutException {
      JovxNetworkTelemetry.record(
        kind: 'AUTH',
        target: 'refresh_token',
        durationMs: stopwatch.elapsedMilliseconds,
        errorCode: 'NETWORK_TIMEOUT',
      );
      throw JovxApiException('NETWORK_TIMEOUT');
    } on http.ClientException catch (e) {
      JovxNetworkTelemetry.record(
        kind: 'AUTH',
        target: 'refresh_token',
        durationMs: stopwatch.elapsedMilliseconds,
        errorCode: 'NETWORK_ERROR',
      );
      throw JovxApiException(
        'NETWORK_ERROR',
        data: {'message': e.message},
      );
    }

    JovxNetworkTelemetry.record(
      kind: 'AUTH',
      target: 'refresh_token',
      status: response.statusCode,
      durationMs: stopwatch.elapsedMilliseconds,
    );

    final data = _decode(response.body);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['access_token'] == null ||
        data['refresh_token'] == null) {
      throw JovxApiException(
        'SESSION_REFRESH_FAILED',
        status: response.statusCode,
        data: data,
      );
    }

    final fresh = StoredSession(
      accessToken: data['access_token'].toString(),
      refreshToken: data['refresh_token'].toString(),
      expiresAt: (data['expires_at'] as num?)?.toInt(),
    );

    if (role == JovxSessionRole.partner) {
      await _sessions.writePartner(
        fresh,
        expectedGeneration: sessionGeneration,
      );
      if (_sessions.partnerGeneration != sessionGeneration) {
        throw JovxApiException('SESSION_CHANGED');
      }
    } else if (role == JovxSessionRole.courier) {
      await _sessions.writeCourier(
        fresh,
        expectedGeneration: sessionGeneration,
      );
      if (_sessions.courierGeneration != sessionGeneration) {
        throw JovxApiException('SESSION_CHANGED');
      }
    } else {
      await _sessions.writeMember(
        fresh,
        expectedGeneration: sessionGeneration,
      );
      if (_sessions.memberGeneration != sessionGeneration) {
        throw JovxApiException('SESSION_CHANGED');
      }
    }
    return fresh;
  }

  Map<String, dynamic> _decode(String raw) {
    if (raw.trim().isEmpty) return {};
    try {
      final x = jsonDecode(raw);
      if (x is Map) return Map<String, dynamic>.from(x);
      return {'data': x};
    } catch (_) {
      return {'raw': raw};
    }
  }
}
