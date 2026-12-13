import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/platform/admin_media_picker.dart';
import '../../../core/theme/admin_tokens.dart';
import '../domain/ad_image_spec.dart';
import 'ad_crop_geometry.dart';
import 'ad_image_strings.dart';

/// Crops the picked file to the ad ratio and pops the path of the cropped
/// JPEG, or null when the administrator backs out.
class AdImageCropScreen extends StatefulWidget {
  final String sourcePath;

  /// Crops the file; tests replace the native call.
  final Future<String?> Function({
    required String sourcePath,
    required Rect rect,
  })?
  crop;

  const AdImageCropScreen({super.key, required this.sourcePath, this.crop});

  @override
  State<AdImageCropScreen> createState() => _AdImageCropScreenState();
}

class _AdImageCropScreenState extends State<AdImageCropScreen> {
  int? _width;
  int? _height;
  String? _loadError;
  AdCropGeometry? _geometry;
  bool _working = false;

  double _startZoom = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  @override
  void initState() {
    super.initState();
    _readSize();
  }

  Future<void> _readSize() async {
    try {
      final bytes = await File(widget.sourcePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final w = frame.image.width;
      final h = frame.image.height;
      frame.image.dispose();
      codec.dispose();
      if (mounted) {
        setState(() {
          _width = w;
          _height = h;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadError = AdImageStrings.cropReadFailed);
    }
  }

  /// The frame was laid out (again): start centred, or keep the old crop.
  void _layout(Size frame) {
    final current = _geometry;
    if (current != null && current.viewport == frame) return;
    final fresh = AdCropGeometry.initial(
      imageWidth: _width!,
      imageHeight: _height!,
      viewport: frame,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _geometry = fresh);
    });
  }

  void _reset() {
    final g = _geometry;
    if (g == null) return;
    setState(
      () => _geometry = AdCropGeometry.initial(
        imageWidth: g.imageWidth,
        imageHeight: g.imageHeight,
        viewport: g.viewport,
      ),
    );
  }

  Future<void> _done() async {
    final g = _geometry;
    if (_working || g == null) return;
    setState(() => _working = true);
    try {
      final path = await (widget.crop ?? _nativeCrop)(
        sourcePath: widget.sourcePath,
        rect: g.sourceRect,
      );
      if (mounted && path != null && path.isNotEmpty) Navigator.pop(context, path);
    } on PlatformException catch (error) {
      if (!mounted) return;
      final text = switch (error.code) {
        'CROP_INVALID' => AdImageStrings.cropInvalid,
        'CROP_FILE_NOT_FOUND' => AdImageStrings.cropMissing,
        'CROP_ENCODE_FAILED' => AdImageStrings.cropTooBig,
        _ => AdImageStrings.cropFailed,
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  static Future<String?> _nativeCrop({
    required String sourcePath,
    required Rect rect,
  }) => AdminMediaPicker.cropAdImage(
    sourcePath: sourcePath,
    left: rect.left,
    top: rect.top,
    width: rect.width,
    height: rect.height,
    outputWidth: AdImageSpec.outputWidth,
    outputHeight: AdImageSpec.outputHeight,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AdImageStrings.cropTitle)),
    body: SafeArea(
      child: _loadError != null
          ? Center(child: Text(_loadError!, key: const Key('ad-crop-error')))
          : _width == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                const Text(
                  AdImageStrings.cropHint,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, box) {
                    final frame = Size(box.maxWidth, box.maxWidth / AdImageSpec.ratio);
                    _layout(frame);
                    return _Frame(
                      size: frame,
                      path: widget.sourcePath,
                      geometry: _geometry,
                      onStart: (d) {
                        final g = _geometry;
                        if (g == null) return;
                        _startZoom = g.zoom;
                        _startOffset = g.offset;
                        _startFocal = d.localFocalPoint;
                      },
                      onUpdate: (d) {
                        final g = _geometry;
                        if (g == null) return;
                        setState(
                          () => _geometry = g.zoomedAround(
                            _startFocal,
                            toZoom: _startZoom * d.scale,
                            startZoom: _startZoom,
                            startOffset: _startOffset,
                            focalNow: d.localFocalPoint,
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),
                _ZoomRow(
                  zoom: _geometry?.zoom ?? 1,
                  onChanged: (v) {
                    final g = _geometry;
                    if (g != null) setState(() => _geometry = g.zoomedTo(v));
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('ad-crop-reset'),
                        onPressed: _working ? null : _reset,
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: const Text(AdImageStrings.cropReset),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('ad-crop-done'),
                        onPressed: _working || _geometry == null ? null : _done,
                        icon: _working
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.crop_rounded),
                        label: Text(
                          _working ? AdImageStrings.cropWorking : AdImageStrings.cropDone,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    ),
  );
}

class _Frame extends StatelessWidget {
  final Size size;
  final String path;
  final AdCropGeometry? geometry;
  final GestureScaleStartCallback onStart;
  final GestureScaleUpdateCallback onUpdate;
  const _Frame({
    required this.size,
    required this.path,
    required this.geometry,
    required this.onStart,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final g = geometry;
    return Container(
      key: const Key('ad-crop-frame'),
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: AdminPalette.mediaBlack,
        borderRadius: BorderRadius.circular(AdminRadius.medium),
        border: Border.all(color: AdminPalette.gold, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: onStart,
        onScaleUpdate: onUpdate,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (g != null)
              Positioned(
                left: g.offset.dx,
                top: g.offset.dy,
                width: g.displayed.width,
                height: g.displayed.height,
                child: Image.file(
                  File(path),
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
              ),
            const IgnorePointer(child: CustomPaint(painter: _GridPainter())),
            PositionedDirectional(
              end: 10,
              bottom: 8,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AdminPalette.mediaShade,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Text(
                    AdImageSpec.ratioLabel,
                    style: const TextStyle(
                      color: AdminPalette.surface,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomRow extends StatelessWidget {
  final double zoom;
  final ValueChanged<double> onChanged;
  const _ZoomRow({required this.zoom, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filledTonal(
        tooltip: AdImageStrings.zoomOut,
        onPressed: zoom <= 1 ? null : () => onChanged(zoom - .25),
        icon: const Icon(Icons.remove_rounded),
      ),
      Expanded(
        child: Slider(
          value: zoom.clamp(1.0, AdCropGeometry.maxZoom).toDouble(),
          min: 1,
          max: AdCropGeometry.maxZoom,
          divisions: 16,
          label: '${zoom.toStringAsFixed(1)}×',
          onChanged: onChanged,
        ),
      ),
      IconButton.filledTonal(
        tooltip: AdImageStrings.zoomIn,
        onPressed: zoom >= AdCropGeometry.maxZoom ? null : () => onChanged(zoom + .25),
        icon: const Icon(Icons.add_rounded),
      ),
    ],
  );
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AdminPalette.surface.withValues(alpha: .45)
      ..strokeWidth = 1;
    for (final f in const [1 / 3, 2 / 3]) {
      canvas.drawLine(Offset(size.width * f, 0), Offset(size.width * f, size.height), paint);
      canvas.drawLine(Offset(0, size.height * f), Offset(size.width, size.height * f), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
