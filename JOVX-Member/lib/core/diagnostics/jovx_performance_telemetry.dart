import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Lightweight, in-process performance telemetry for JOVX.
///
/// Nothing is uploaded and no URL, token, member id, PIN, address, or payload
/// is stored. The data exists only for the current process and is exposed from
/// the in-app diagnostics screen so performance regressions can be measured
/// instead of guessed.
class JovxPerformanceTrace {
  final String category;
  final String name;
  final int durationMs;
  final DateTime at;
  final String outcome;
  final String detail;

  const JovxPerformanceTrace({
    required this.category,
    required this.name,
    required this.durationMs,
    required this.at,
    required this.outcome,
    this.detail = '',
  });

  bool get success => outcome == 'ok';
}

class JovxCacheMetric {
  final String name;
  final int hits;
  final int misses;
  final int writes;
  final int errors;

  const JovxCacheMetric({
    required this.name,
    required this.hits,
    required this.misses,
    required this.writes,
    required this.errors,
  });

  int get reads => hits + misses;
  double get hitRate => reads == 0 ? 0 : hits / reads;
}

class JovxFrameMetrics {
  final int count;
  final double averageMs;
  final double p95Ms;
  final double worstMs;
  final int over16Ms;
  final int over32Ms;
  final int over50Ms;

  const JovxFrameMetrics({
    required this.count,
    required this.averageMs,
    required this.p95Ms,
    required this.worstMs,
    required this.over16Ms,
    required this.over32Ms,
    required this.over50Ms,
  });

  double get over32Rate => count == 0 ? 0 : over32Ms / count;
}

class _MutableCacheMetric {
  int hits = 0;
  int misses = 0;
  int writes = 0;
  int errors = 0;
}

class JovxPerformanceTelemetry {
  JovxPerformanceTelemetry._();

  static const int _maxRows = 80;
  static const int _maxFrameSamples = 180;

  static final Stopwatch _startup = Stopwatch();
  static final List<JovxPerformanceTrace> _rows = <JovxPerformanceTrace>[];
  static final Map<String, _MutableCacheMetric> _cache =
      <String, _MutableCacheMetric>{};
  static final List<double> _frameSamplesMs = <double>[];

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static bool _framesStarted = false;
  static int _frameCount = 0;
  static double _frameTotalMs = 0;
  static double _frameWorstMs = 0;
  static int _framesOver16 = 0;
  static int _framesOver32 = 0;
  static int _framesOver50 = 0;

  static int? _firstFrameMs;
  static int? _startupCompleteMs;

  static List<JovxPerformanceTrace> get recent =>
      List<JovxPerformanceTrace>.unmodifiable(_rows);

  static int? get firstFrameMs => _firstFrameMs;
  static int get startupElapsedMs =>
      _startupCompleteMs ?? (_startup.isRunning ? _startup.elapsedMilliseconds : 0);

  static void startStartup() {
    if (_startup.isRunning) return;
    _startup.start();
    markStartup('binding_ready');
  }

  static void markStartup(String name, {String detail = ''}) {
    if (!_startup.isRunning) _startup.start();
    final elapsed = _startup.elapsedMilliseconds;
    if (name == 'first_flutter_frame') _firstFrameMs ??= elapsed;
    if (name == 'controller_ready') _startupCompleteMs ??= elapsed;
    _record(
      category: 'startup',
      name: name,
      durationMs: elapsed,
      detail: detail,
    );
  }

  static Future<T> measureAsync<T>(
    String name,
    Future<T> Function() action, {
    String category = 'operation',
    String detail = '',
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final result = await action();
      recordDuration(
        category: category,
        name: name,
        durationMs: stopwatch.elapsedMilliseconds,
        detail: detail,
      );
      return result;
    } catch (_) {
      recordDuration(
        category: category,
        name: name,
        durationMs: stopwatch.elapsedMilliseconds,
        outcome: 'error',
        detail: detail,
      );
      rethrow;
    }
  }

  static void recordDuration({
    required String category,
    required String name,
    required int durationMs,
    String outcome = 'ok',
    String detail = '',
  }) {
    _record(
      category: category,
      name: name,
      durationMs: durationMs,
      outcome: outcome,
      detail: detail,
    );
  }

  static void recordCacheHit(String name) {
    _counter(name).hits += 1;
  }

  static void recordCacheMiss(String name) {
    _counter(name).misses += 1;
  }

  static void recordCacheWrite(String name) {
    _counter(name).writes += 1;
  }

  static void recordCacheError(String name) {
    _counter(name).errors += 1;
  }

  static List<JovxCacheMetric> get cacheMetrics {
    final rows = _cache.entries
        .map(
          (entry) => JovxCacheMetric(
            name: entry.key,
            hits: entry.value.hits,
            misses: entry.value.misses,
            writes: entry.value.writes,
            errors: entry.value.errors,
          ),
        )
        .toList();
    rows.sort((a, b) => a.name.compareTo(b.name));
    return List<JovxCacheMetric>.unmodifiable(rows);
  }

  static void startFrameTracking() {
    if (_framesStarted) return;
    _framesStarted = true;
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  static void _onFrameTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      final ms = timing.totalSpan.inMicroseconds / 1000.0;
      _frameCount += 1;
      _frameTotalMs += ms;
      if (ms > _frameWorstMs) _frameWorstMs = ms;
      if (ms > 16.7) _framesOver16 += 1;
      if (ms > 32.0) _framesOver32 += 1;
      if (ms > 50.0) _framesOver50 += 1;
      _frameSamplesMs.add(ms);
      if (_frameSamplesMs.length > _maxFrameSamples) {
        _frameSamplesMs.removeAt(0);
      }
    }
    // Deliberately do not notify on every frame; diagnostics refreshes itself.
  }

  static JovxFrameMetrics get frameMetrics {
    final sorted = List<double>.from(_frameSamplesMs)..sort();
    final p95 = sorted.isEmpty
        ? 0.0
        : sorted[((sorted.length - 1) * .95).round()];
    return JovxFrameMetrics(
      count: _frameCount,
      averageMs: _frameCount == 0 ? 0 : _frameTotalMs / _frameCount,
      p95Ms: p95,
      worstMs: _frameWorstMs,
      over16Ms: _framesOver16,
      over32Ms: _framesOver32,
      over50Ms: _framesOver50,
    );
  }

  static void clearOperational() {
    _rows.removeWhere((row) => row.category != 'startup');
    _cache.clear();
    _frameSamplesMs.clear();
    _frameCount = 0;
    _frameTotalMs = 0;
    _frameWorstMs = 0;
    _framesOver16 = 0;
    _framesOver32 = 0;
    _framesOver50 = 0;
    revision.value += 1;
  }

  static _MutableCacheMetric _counter(String name) =>
      _cache.putIfAbsent(name, _MutableCacheMetric.new);

  static void _record({
    required String category,
    required String name,
    required int durationMs,
    String outcome = 'ok',
    String detail = '',
  }) {
    _rows.insert(
      0,
      JovxPerformanceTrace(
        category: category,
        name: name,
        durationMs: durationMs,
        at: DateTime.now(),
        outcome: outcome,
        detail: detail,
      ),
    );
    if (_rows.length > _maxRows) {
      _rows.removeRange(_maxRows, _rows.length);
    }
    revision.value += 1;
    if (kDebugMode || kProfileMode) {
      debugPrint(
        '[JOVX PERF] $category $name ${durationMs}ms $outcome'
        '${detail.isEmpty ? '' : ' · $detail'}',
      );
    }
  }
}
