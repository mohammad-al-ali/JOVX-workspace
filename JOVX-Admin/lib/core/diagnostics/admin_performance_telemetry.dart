
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Lightweight in-process performance measurements for JOVX Admin.
///
/// No token, PIN, request body, URL query value, member id, or user data is
/// recorded. Profile/debug output contains only operation names, HTTP status
/// codes, and durations.
class AdminPerformanceTelemetry {
  AdminPerformanceTelemetry._();

  static final Stopwatch _startup = Stopwatch();
  static bool _framesStarted = false;
  static int _frameCount = 0;
  static double _frameTotalMs = 0;
  static double _frameWorstMs = 0;
  static int _framesOver32 = 0;

  static void startStartup() {
    if (_startup.isRunning) return;
    _startup.start();
    markStartup('binding_ready');
  }

  static void markStartup(String name) {
    if (!_startup.isRunning) _startup.start();
    _emit('STARTUP', name, _startup.elapsedMilliseconds, 'ok');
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
      if (ms > 32.0) _framesOver32 += 1;
    }
    if ((kDebugMode || kProfileMode) && _frameCount > 0 && _frameCount % 120 == 0) {
      final avg = (_frameTotalMs / _frameCount).toStringAsFixed(1);
      final worst = _frameWorstMs.toStringAsFixed(1);
      debugPrint('[JOVX ADMIN PERF] FRAME summary avg=${avg}ms worst=${worst}ms over32=$_framesOver32 count=$_frameCount');
    }
  }

  static void recordDuration(
    String category,
    String name,
    int durationMs, {
    String outcome = 'ok',
  }) {
    _emit(category.toUpperCase(), name, durationMs, outcome);
  }

  static void recordNetwork({
    required String method,
    required String target,
    required int durationMs,
    int? status,
    String error = '',
  }) {
    final outcome = error.isNotEmpty ? error : (status?.toString() ?? 'no_status');
    _emit('NET', '${method.toUpperCase()} $target', durationMs, outcome);
  }

  static void _emit(String category, String name, int durationMs, String outcome) {
    if (!kDebugMode && !kProfileMode) return;
    debugPrint('[JOVX ADMIN PERF] $category $name ${durationMs}ms $outcome');
  }
}
