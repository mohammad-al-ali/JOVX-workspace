import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'crop_geometry.dart';
import 'image_upload_spec.dart';
import 'image_upload_strings.dart';

/// Cuts the picked file to [crop]'s ratio and pops the path of the result, or
/// null when the person backs out.
class ImageCropScreen extends StatefulWidget {
  const ImageCropScreen({super.key, required this.sourcePath, required this.crop});

  final String sourcePath;
  final ImageCropSpec crop;

  @override
  State<ImageCropScreen> createState() => _ImageCropScreenState();
}

class _ImageCropScreenState extends State<ImageCropScreen> {
  int? _width;
  int? _height;
  String? _loadError;
  CropGeometry? _geometry;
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
      if (mounted) setState(() => _loadError = ImageUploadStrings.unreadable);
    }
  }

  /// The frame was laid out (again): start centred, or keep the old crop.
  void _layout(Size frame) {
    final current = _geometry;
    if (current != null && current.viewport == frame) return;
    final fresh = CropGeometry.initial(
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
      () => _geometry = CropGeometry.initial(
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
      final path = await widget.crop.crop(
        sourcePath: widget.sourcePath,
        rect: g.sourceRect,
      );
      if (mounted && path != null && path.isNotEmpty) Navigator.pop(context, path);
    } on PlatformException catch (error) {
      if (!mounted) return;
      final text = switch (error.code) {
        'CROP_INVALID' => ImageUploadStrings.cropInvalid,
        'CROP_FILE_NOT_FOUND' => ImageUploadStrings.cropMissing,
        'CROP_ENCODE_FAILED' => ImageUploadStrings.cropTooBig,
        _ => ImageUploadStrings.cropFailed,
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  // Right-to-left like the preview, whatever the app's direction.
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text(ImageUploadStrings.cropTitle)),
      body: SafeArea(
        child: _loadError != null
            ? Center(child: Text(_loadError!, key: const Key('image-crop-error')))
            : _width == null
            ? const Center(child: CircularProgressIndicator())
            : _editor(),
      ),
    ),
  );

  Widget _editor() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    children: [
      const Text(
        ImageUploadStrings.cropHint,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, box) {
          final ratio = widget.crop.aspectRatio;
          final frame = Size(box.maxWidth, box.maxWidth / ratio);
          _layout(frame);
          return _Frame(
            size: frame,
            path: widget.sourcePath,
            ratioLabel: widget.crop.ratioLabel,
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
              key: const Key('image-crop-reset'),
              onPressed: _working ? null : _reset,
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text(ImageUploadStrings.cropReset),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              key: const Key('image-crop-done'),
              onPressed: _working || _geometry == null ? null : _done,
              icon: _working
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.crop_rounded),
              label: Text(
                _working ? ImageUploadStrings.cropWorking : ImageUploadStrings.cropDone,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.size,
    required this.path,
    required this.ratioLabel,
    required this.geometry,
    required this.onStart,
    required this.onUpdate,
  });

  final Size size;
  final String path;
  final String ratioLabel;
  final CropGeometry? geometry;
  final GestureScaleStartCallback onStart;
  final GestureScaleUpdateCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final g = geometry;
    return Container(
      key: const Key('image-crop-frame'),
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.secondary, width: 2),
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
                  color: Color(0x99000000),
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Text(
                    ratioLabel,
                    style: const TextStyle(
                      color: Colors.white,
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
  const _ZoomRow({required this.zoom, required this.onChanged});

  final double zoom;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filledTonal(
        tooltip: ImageUploadStrings.zoomOut,
        onPressed: zoom <= 1 ? null : () => onChanged(zoom - .25),
        icon: const Icon(Icons.remove_rounded),
      ),
      Expanded(
        child: Slider(
          value: zoom.clamp(1.0, CropGeometry.maxZoom).toDouble(),
          min: 1,
          max: CropGeometry.maxZoom,
          divisions: 16,
          label: '${zoom.toStringAsFixed(1)}×',
          onChanged: onChanged,
        ),
      ),
      IconButton.filledTonal(
        tooltip: ImageUploadStrings.zoomIn,
        onPressed: zoom >= CropGeometry.maxZoom ? null : () => onChanged(zoom + .25),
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
      ..color = Colors.white.withValues(alpha: .45)
      ..strokeWidth = 1;
    for (final f in const [1 / 3, 2 / 3]) {
      canvas.drawLine(Offset(size.width * f, 0), Offset(size.width * f, size.height), paint);
      canvas.drawLine(Offset(0, size.height * f), Offset(size.width, size.height * f), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
