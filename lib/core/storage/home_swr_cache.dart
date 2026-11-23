import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../diagnostics/jovx_performance_telemetry.dart';
import 'session_store.dart';

/// Small persistent cache for Home-only, non-authoritative snapshots.
///
/// The cache exists to make Home useful immediately after process restart.
/// Every cached value is followed by a silent network refresh (SWR). Member
/// values are namespaced by a one-way fingerprint of the JWT subject so
/// cached balances/counts do not bleed into another signed-in member.
class HomeSwrCache {
  static const _prefix = 'jovx.home_swr.v1';

  Future<dynamic> read(
    String name, {
    StoredSession? session,
    Duration retention = const Duration(days: 7),
  }) async {
    final metric = 'home.$name';
    final stopwatch = Stopwatch()..start();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(name, session));
      if (raw == null || raw.isEmpty) {
        JovxPerformanceTelemetry.recordCacheMiss(metric);
        JovxPerformanceTelemetry.recordDuration(
          category: 'cache_read',
          name: metric,
          durationMs: stopwatch.elapsedMilliseconds,
          outcome: 'miss',
        );
        return null;
      }

      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        JovxPerformanceTelemetry.recordCacheError(metric);
        return null;
      }
      final envelope = Map<String, dynamic>.from(decoded);
      final savedAtMs = (envelope['saved_at'] as num?)?.toInt();
      if (savedAtMs == null) {
        JovxPerformanceTelemetry.recordCacheError(metric);
        return null;
      }

      final savedAt = DateTime.fromMillisecondsSinceEpoch(savedAtMs);
      final age = DateTime.now().difference(savedAt);
      if (!age.isNegative && age > retention) {
        await prefs.remove(_key(name, session));
        JovxPerformanceTelemetry.recordCacheMiss(metric);
        JovxPerformanceTelemetry.recordDuration(
          category: 'cache_read',
          name: metric,
          durationMs: stopwatch.elapsedMilliseconds,
          outcome: 'expired',
        );
        return null;
      }

      JovxPerformanceTelemetry.recordCacheHit(metric);
      JovxPerformanceTelemetry.recordDuration(
        category: 'cache_read',
        name: metric,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      return envelope['data'];
    } catch (_) {
      JovxPerformanceTelemetry.recordCacheError(metric);
      JovxPerformanceTelemetry.recordDuration(
        category: 'cache_read',
        name: metric,
        durationMs: stopwatch.elapsedMilliseconds,
        outcome: 'error',
      );
      return null;
    }
  }

  Future<void> write(
    String name,
    Object? data, {
    StoredSession? session,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key(name, session),
        jsonEncode({
          'saved_at': DateTime.now().millisecondsSinceEpoch,
          'data': data,
        }),
      );
      JovxPerformanceTelemetry.recordCacheWrite('home.$name');
    } catch (_) {
      JovxPerformanceTelemetry.recordCacheError('home.$name');
      // Home cache is an optimization only; persistence failure is harmless.
    }
  }

  String _key(String name, StoredSession? session) {
    if (session == null) return '$_prefix.global.$name';
    final subject = _jwtSubject(session.accessToken) ?? session.accessToken;
    return '$_prefix.member.${_fingerprint(subject)}.$name';
  }

  String? _jwtSubject(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      final normalized = base64Url.normalize(parts[1]);
      final payload = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (payload is! Map) return null;
      final subject = payload['sub']?.toString().trim();
      return subject == null || subject.isEmpty ? null : subject;
    } catch (_) {
      return null;
    }
  }

  /// Stable FNV-1a fingerprint. This is only a cache namespace, not a secret
  /// or an authentication primitive. The access token itself is never stored.
  String _fingerprint(String value) {
    var hash = 0x811C9DC5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
