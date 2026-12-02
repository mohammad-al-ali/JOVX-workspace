import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../diagnostics/jovx_performance_telemetry.dart';
import '../network/jovx_http_clients.dart';

/// Persistent disk cache for public JOVX images.
///
/// V2 keeps a process-wide in-memory index of files already present on disk.
/// Widget builds only consult that memory index; no `existsSync`, `statSync`,
/// or `lengthSync` calls are performed on Flutter's UI thread.
///
/// The index is warmed asynchronously after app start. Concurrent downloads
/// are deduplicated, writes are atomic, and URL/version changes naturally
/// produce a new cache key.
///
/// A browser has no file system, so on the web nothing is cached here.
class JovxDiskImageCache {
  JovxDiskImageCache._();

  static const String _folderName = 'jovx_image_cache_v1';
  static const int _maxBytes = 160 * 1024 * 1024;
  static const int _minimumValidBytes = 64;

  static final Map<String, Future<File?>> _inFlight = <String, Future<File?>>{};
  static final Set<String> _readyPaths = <String>{};

  static Future<void>? _indexFuture;
  static bool _indexReady = false;
  static bool _cleanupScheduled = false;

  static Directory get _directory =>
      Directory('${Directory.systemTemp.path}/$_folderName');

  /// Starts/awaits the one-time asynchronous disk index scan.
  ///
  /// Safe to fire-and-forget from startup. It never performs synchronous file
  /// I/O and never blocks Flutter's first frame.
  static Future<void> warmUp() {
    if (_indexReady) return Future<void>.value();
    return _indexFuture ??= _buildIndex();
  }

  static Future<void> _buildIndex() async {
    try {
      if (!await _directory.exists()) {
        _indexReady = true;
        return;
      }

      final discovered = <String>{};
      await for (final entity in _directory.list(followLinks: false)) {
        if (entity is! File) continue;
        if (entity.path.endsWith('.part')) {
          // Leftovers can only come from an interrupted atomic download.
          try {
            await entity.delete();
          } catch (_) {}
          continue;
        }

        try {
          final stat = await entity.stat();
          if (stat.size > _minimumValidBytes) {
            discovered.add(entity.path);
          } else {
            try {
              await entity.delete();
            } catch (_) {}
          }
        } catch (_) {}
      }

      // addAll is intentional: a download may have completed while the scan
      // was in progress. Never replace the set and accidentally lose it.
      _readyPaths.addAll(discovered);
    } catch (_) {
      // Cache failure must never prevent network fallback or app startup.
    } finally {
      _indexReady = true;
    }
  }

  static String _stableHash(String input) {
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final unit in input.codeUnits) {
      h1 ^= unit;
      h1 = (h1 * 0x01000193) & 0xffffffff;
      h2 = (h2 + unit) & 0xffffffff;
      h2 ^= (h2 << 13) & 0xffffffff;
      h2 ^= h2 >> 17;
      h2 ^= (h2 << 5) & 0xffffffff;
      h2 &= 0xffffffff;
    }
    final a = h1.toRadixString(16).padLeft(8, '0');
    final b = h2.toRadixString(16).padLeft(8, '0');
    return '$a$b';
  }

  static int _canonicalNetworkWidth(int width) {
    if (width <= 0) return 0;
    if (width <= 720) return 720;
    if (width <= 1080) return 1080;
    return width;
  }

  static File fileFor(
    String sourceUrl, {
    int networkWidth = 0,
  }) {
    final effectiveWidth = _canonicalNetworkWidth(networkWidth);
    final key = '$sourceUrl|w:$effectiveWidth|v:1';
    return File('${_directory.path}/${_stableHash(key)}.img');
  }

  /// Pure memory lookup. Safe to call from a widget build method.
  ///
  /// Before [warmUp] completes it intentionally returns null instead of doing
  /// a synchronous disk probe. [ensure] will await the index asynchronously.
  static File? peek(
    String sourceUrl, {
    int networkWidth = 0,
  }) {
    if (kIsWeb || !_indexReady) return null;
    final file = fileFor(sourceUrl, networkWidth: networkWidth);
    return _readyPaths.contains(file.path) ? file : null;
  }

  /// Returns whether this process already knows the image is on disk.
  /// This method is deliberately memory-only.
  static bool has(
    String sourceUrl, {
    int networkWidth = 0,
  }) =>
      peek(sourceUrl, networkWidth: networkWidth) != null;

  static String optimizedSupabaseUrl(
    String sourceUrl, {
    required int width,
    int quality = 78,
  }) {
    if (width <= 0) return sourceUrl;
    final uri = Uri.tryParse(sourceUrl);
    if (uri == null || uri.scheme != 'https') return sourceUrl;
    const marker = '/storage/v1/object/public/';
    if (!uri.path.contains(marker)) return sourceUrl;

    final optimizedPath = uri.path.replaceFirst(
      marker,
      '/storage/v1/render/image/public/',
    );
    final query = <String, String>{
      ...uri.queryParameters,
      'width': width.toString(),
      'quality': quality.toString(),
      'resize': 'cover',
    };
    return uri.replace(path: optimizedPath, queryParameters: query).toString();
  }

  static Future<File?> ensure(
    String sourceUrl, {
    Map<String, String>? headers,
    int networkWidth = 0,
    bool optimizeSupabase = true,
  }) async {
    final clean = sourceUrl.trim();
    if (kIsWeb || clean.isEmpty) return null;
    final uri = Uri.tryParse(clean);
    if (uri == null || uri.scheme != 'https') return null;

    final effectiveWidth = _canonicalNetworkWidth(networkWidth);
    await warmUp();

    final cached = peek(clean, networkWidth: effectiveWidth);
    if (cached != null) {
      JovxPerformanceTelemetry.recordCacheHit('image.disk');
      return cached;
    }

    JovxPerformanceTelemetry.recordCacheMiss('image.disk');
    final target = fileFor(clean, networkWidth: effectiveWidth);
    final key = target.path;
    return _inFlight.putIfAbsent(
      key,
      () => _download(
        clean,
        target: target,
        headers: headers,
        networkWidth: effectiveWidth,
        optimizeSupabase: optimizeSupabase,
      ).whenComplete(() {
        // Do not return remove(): its value is this very Future. Returning it
        // makes completion wait on itself after a successful download.
        _inFlight.remove(key);
      }),
    );
  }

  static Future<File?> _download(
    String sourceUrl, {
    required File target,
    Map<String, String>? headers,
    required int networkWidth,
    required bool optimizeSupabase,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      await _directory.create(recursive: true);
      final optimized = optimizeSupabase
          ? optimizedSupabaseUrl(sourceUrl, width: networkWidth)
          : sourceUrl;

      http.Response? response;
      final candidates = optimized == sourceUrl
          ? <String>[sourceUrl]
          : <String>[optimized, sourceUrl];
      for (final candidate in candidates) {
        try {
          final current = await JovxHttpClients.media
              .get(Uri.parse(candidate), headers: headers)
              .timeout(const Duration(seconds: 18));
          final contentType = current.headers['content-type'] ?? '';
          if (current.statusCode >= 200 &&
              current.statusCode < 300 &&
              current.bodyBytes.length > _minimumValidBytes &&
              (contentType.isEmpty || contentType.startsWith('image/'))) {
            response = current;
            break;
          }
        } catch (_) {
          // If transformed delivery is unavailable, fall through to the
          // original public object URL before giving up.
        }
      }
      if (response == null) {
        JovxPerformanceTelemetry.recordCacheError('image.disk');
        JovxPerformanceTelemetry.recordDuration(
          category: 'media',
          name: 'image_download',
          durationMs: stopwatch.elapsedMilliseconds,
          outcome: 'error',
        );
        return null;
      }

      final tmp = File('${target.path}.part');
      await tmp.writeAsBytes(response.bodyBytes, flush: true);
      if (await target.exists()) await target.delete();
      await tmp.rename(target.path);

      // Update memory immediately after the atomic rename. Subsequent widget
      // builds can use the file without touching the file system.
      _readyPaths.add(target.path);
      JovxPerformanceTelemetry.recordCacheWrite('image.disk');
      JovxPerformanceTelemetry.recordDuration(
        category: 'media',
        name: 'image_download',
        durationMs: stopwatch.elapsedMilliseconds,
        detail: 'bytes=${response.bodyBytes.length}',
      );
      _scheduleCleanup();
      return target;
    } catch (_) {
      JovxPerformanceTelemetry.recordCacheError('image.disk');
      JovxPerformanceTelemetry.recordDuration(
        category: 'media',
        name: 'image_download',
        durationMs: stopwatch.elapsedMilliseconds,
        outcome: 'error',
      );
      return null;
    }
  }

  static Future<void> evict(
    String sourceUrl, {
    int networkWidth = 0,
  }) async {
    if (kIsWeb) return;
    final file = fileFor(sourceUrl, networkWidth: networkWidth);
    // Remove from memory before the first await so a fire-and-forget eviction
    // cannot serve a known-bad file to a later build in this event loop.
    _readyPaths.remove(file.path);
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  static Future<void> prefetch(
    Iterable<String> urls, {
    Map<String, String>? headers,
    int networkWidth = 0,
    int limit = 6,
  }) async {
    final unique = <String>[];
    final seen = <String>{};
    for (final raw in urls) {
      final url = raw.trim();
      if (url.isEmpty || !seen.add(url)) continue;
      unique.add(url);
      if (unique.length >= limit) break;
    }
    if (unique.isEmpty) return;

    await warmUp();

    // Keep startup bandwidth controlled: at most two image requests at once.
    for (var i = 0; i < unique.length; i += 2) {
      final batch = unique.skip(i).take(2);
      await Future.wait(
        batch.map(
          (url) => ensure(
            url,
            headers: headers,
            networkWidth: networkWidth,
          ),
        ),
      );
    }
  }

  static void _scheduleCleanup() {
    if (_cleanupScheduled) return;
    _cleanupScheduled = true;
    unawaited(
      Future<void>.delayed(const Duration(seconds: 2), () async {
        try {
          await _cleanup();
        } finally {
          _cleanupScheduled = false;
        }
      }),
    );
  }

  static Future<void> _cleanup() async {
    try {
      if (!await _directory.exists()) return;
      final files = await _directory
          .list(followLinks: false)
          .where((entity) => entity is File && !entity.path.endsWith('.part'))
          .cast<File>()
          .toList();
      var total = 0;
      final entries = <({File file, int size, DateTime modified})>[];
      for (final file in files) {
        try {
          final stat = await file.stat();
          total += stat.size;
          entries.add((file: file, size: stat.size, modified: stat.modified));
        } catch (_) {}
      }
      if (total <= _maxBytes) return;

      entries.sort((a, b) => a.modified.compareTo(b.modified));
      final targetBytes = (_maxBytes * .78).round();
      for (final entry in entries) {
        if (total <= targetBytes) break;
        try {
          await entry.file.delete();
          _readyPaths.remove(entry.file.path);
          total -= entry.size;
        } catch (_) {}
      }
    } catch (_) {}
  }
}
