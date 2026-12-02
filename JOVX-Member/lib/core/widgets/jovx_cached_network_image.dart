import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../diagnostics/jovx_performance_telemetry.dart';
import '../storage/jovx_disk_image_cache.dart';

/// Persistent image widget for partner/store covers.
///
/// V2 never performs synchronous disk I/O from build(). A process-memory cache
/// index provides the instant path for known files, while cold-start disk
/// discovery/download happens asynchronously and is retained by this state.
class JovxCachedNetworkImage extends StatefulWidget {
  final String url;
  final String? fallbackUrl;
  final Map<String, String>? headers;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final FilterQuality filterQuality;
  final int? cacheWidth;
  final int? cacheHeight;
  final int networkWidth;
  final bool optimizeSupabase;
  final Widget Function()? placeholderBuilder;
  final Widget Function()? errorBuilder;

  /// False in a browser, which has no file system and caches images itself.
  final bool useDiskCache;

  const JovxCachedNetworkImage({
    super.key,
    required this.url,
    this.fallbackUrl,
    this.headers,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.filterQuality = FilterQuality.medium,
    this.cacheWidth,
    this.cacheHeight,
    this.networkWidth = 0,
    this.optimizeSupabase = true,
    this.placeholderBuilder,
    this.errorBuilder,
    this.useDiskCache = !kIsWeb,
  });

  @override
  State<JovxCachedNetworkImage> createState() =>
      _JovxCachedNetworkImageState();
}

class _JovxCachedNetworkImageState extends State<JovxCachedNetworkImage> {
  File? _file;
  bool _loading = false;
  bool _failed = false;
  bool _recoveringCorruptFile = false;
  bool _retriedCorruptFile = false;
  bool _usingFallback = false;
  int _generation = 0;

  String get _sourceUrl =>
      (_usingFallback ? widget.fallbackUrl ?? '' : widget.url).trim();

  bool get _canFallback => !_usingFallback &&
      (widget.fallbackUrl?.trim().isNotEmpty ?? false) &&
      widget.fallbackUrl!.trim() != widget.url.trim();

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant JovxCachedNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.fallbackUrl != widget.fallbackUrl ||
        oldWidget.networkWidth != widget.networkWidth ||
        oldWidget.optimizeSupabase != widget.optimizeSupabase ||
        !_sameHeaders(oldWidget.headers, widget.headers)) {
      _resolve();
    }
  }

  bool _sameHeaders(Map<String, String>? a, Map<String, String>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  void _resolve({bool useFallback = false}) {
    final generation = ++_generation;
    _recoveringCorruptFile = false;
    _retriedCorruptFile = false;
    _usingFallback = useFallback;
    if (!widget.useDiskCache) return;
    final clean = _sourceUrl;

    if (clean.isEmpty) {
      if (_canFallback) {
        _resolve(useFallback: true);
        return;
      }
      _file = null;
      _loading = false;
      _failed = true;
      return;
    }

    // Memory-only lookup: zero file-system calls on the UI thread.
    final cached = JovxDiskImageCache.peek(
      clean,
      networkWidth: widget.networkWidth,
    );
    if (cached != null) {
      JovxPerformanceTelemetry.recordCacheHit('image.disk');
      _file = cached;
      _loading = false;
      _failed = false;
      return;
    }

    _file = null;
    _loading = true;
    _failed = false;

    unawaited(
      JovxDiskImageCache.ensure(
        clean,
        headers: widget.headers,
        networkWidth: widget.networkWidth,
        optimizeSupabase: widget.optimizeSupabase,
      ).then((file) {
        if (!mounted || generation != _generation) return;
        if (file == null && _canFallback) {
          setState(() => _resolve(useFallback: true));
          return;
        }
        setState(() {
          _file = file;
          _loading = false;
          _failed = file == null;
        });
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.useDiskCache) return _fromNetwork();
    final file = _file;
    if (file != null) return _fromFile(file, _sourceUrl);
    if (_loading) return _placeholder();
    if (_failed) return _fallback();
    return _placeholder();
  }

  Widget _fromNetwork() {
    final primary = widget.url.trim();
    final backup = widget.fallbackUrl?.trim() ?? '';
    final first = primary.isNotEmpty ? primary : backup;
    if (first.isEmpty) return _fallback();
    return _networkImage(
      first,
      onError: backup.isEmpty || backup == first
          ? _fallback
          : () => _networkImage(backup, onError: _fallback),
    );
  }

  Widget _networkImage(String url, {required Widget Function() onError}) {
    final headers = widget.headers;
    return Image.network(
      url,
      key: ValueKey(url),
      // Empty headers would still rule out the plain <img> fallback below.
      headers: headers == null || headers.isEmpty ? null : headers,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      filterQuality: widget.filterQuality,
      gaplessPlayback: true,
      // Hosts that send no CORS headers can still be shown as an <img>.
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      frameBuilder: (_, child, frame, synchronous) =>
          synchronous || frame != null ? child : _placeholder(),
      errorBuilder: (_, _, _) => onError(),
    );
  }

  Widget _fromFile(File file, String sourceUrl) {
    ImageProvider provider = FileImage(file);
    if (widget.cacheWidth != null || widget.cacheHeight != null) {
      provider = ResizeImage.resizeIfNeeded(
        widget.cacheWidth,
        widget.cacheHeight,
        provider,
      );
    }
    return Image(
      key: ValueKey('$sourceUrl:$_generation'),
      image: provider,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      filterQuality: widget.filterQuality,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) {
        unawaited(_recoverFromCorruptFile(sourceUrl, provider));
        return _placeholder();
      },
    );
  }

  Future<void> _recoverFromCorruptFile(
    String sourceUrl,
    ImageProvider provider,
  ) async {
    if (_recoveringCorruptFile || sourceUrl != _sourceUrl) return;
    _recoveringCorruptFile = true;
    final generation = ++_generation;
    // Evict the decoded provider as well as disk bytes before reusing its path.
    await provider.evict();
    await JovxDiskImageCache.evict(
      sourceUrl,
      networkWidth: widget.networkWidth,
    );
    if (!mounted || generation != _generation) return;
    if (_retriedCorruptFile) {
      setState(() {
        if (_canFallback) {
          _resolve(useFallback: true);
        } else {
          _file = null;
          _loading = false;
          _failed = true;
        }
      });
      return;
    }
    _retriedCorruptFile = true;
    final recovered = await JovxDiskImageCache.ensure(
      sourceUrl,
      headers: widget.headers,
      networkWidth: widget.networkWidth,
      // A corrupt transformed response must not be downloaded again.
      optimizeSupabase: false,
    );
    if (!mounted || generation != _generation) return;
    setState(() {
      _recoveringCorruptFile = false;
      if (recovered == null && _canFallback) {
        _resolve(useFallback: true);
        return;
      }
      _file = recovered;
      _loading = false;
      _failed = recovered == null;
    });
  }

  Widget _placeholder() {
    if (widget.placeholderBuilder != null) {
      return widget.placeholderBuilder!();
    }
    return _fallback();
  }

  Widget _fallback() {
    if (widget.errorBuilder != null) return widget.errorBuilder!();
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: const ColoredBox(color: Color(0xFFF2F4F2)),
    );
  }
}
