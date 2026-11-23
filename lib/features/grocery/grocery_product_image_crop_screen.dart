import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/platform/admin_media_picker.dart';
import '../../core/theme/admin_tokens.dart';
import '../../widgets/admin_widgets.dart';

class GroceryProductImageCropScreen extends StatefulWidget {
  final String sourcePath;

  const GroceryProductImageCropScreen({
    super.key,
    required this.sourcePath,
  });

  @override
  State<GroceryProductImageCropScreen> createState() => _GroceryProductImageCropScreenState();
}

class _GroceryProductImageCropScreenState extends State<GroceryProductImageCropScreen> {
  static const double cropAspectRatio = 1;
  static const double maxZoom = 5;

  int? imageWidth;
  int? imageHeight;
  Size viewport = Size.zero;
  double zoom = 1;
  Offset offset = Offset.zero;
  bool viewportReady = false;
  bool processing = false;
  String? loadError;

  double gestureStartZoom = 1;
  Offset gestureStartOffset = Offset.zero;
  Offset gestureStartFocal = Offset.zero;

  @override
  void initState() {
    super.initState();
    _readImageSize();
  }

  Future<void> _readImageSize() async {
    try {
      final bytes = await File(widget.sourcePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final width = frame.image.width;
      final height = frame.image.height;
      frame.image.dispose();
      codec.dispose();
      if (!mounted) return;
      setState(() {
        imageWidth = width;
        imageHeight = height;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loadError = 'تعذر قراءة الصورة المختارة.');
    }
  }

  double get _baseScale {
    if (imageWidth == null || imageHeight == null || viewport.isEmpty) return 1;
    return math.max(
      viewport.width / imageWidth!,
      viewport.height / imageHeight!,
    );
  }

  double get _pixelScale => _baseScale * zoom;

  Size get _displayedSize {
    if (imageWidth == null || imageHeight == null) return Size.zero;
    return Size(imageWidth! * _pixelScale, imageHeight! * _pixelScale);
  }

  Offset _clampOffset(Offset candidate, {double? forZoom}) {
    if (imageWidth == null || imageHeight == null || viewport.isEmpty) return candidate;
    final effectiveZoom = forZoom ?? zoom;
    final scale = _baseScale * effectiveZoom;
    final width = imageWidth! * scale;
    final height = imageHeight! * scale;
    final minX = math.min(0.0, viewport.width - width);
    final minY = math.min(0.0, viewport.height - height);
    return Offset(
      candidate.dx.clamp(minX, 0.0).toDouble(),
      candidate.dy.clamp(minY, 0.0).toDouble(),
    );
  }

  void _configureViewport(Size size) {
    if (size.isEmpty || imageWidth == null || imageHeight == null) return;
    if (viewport == size && viewportReady) return;

    final previousViewport = viewport;
    final previousScale = _pixelScale;
    final previousCenter = previousViewport.isEmpty
        ? null
        : Offset(
            (previousViewport.width / 2 - offset.dx) / previousScale,
            (previousViewport.height / 2 - offset.dy) / previousScale,
          );

    viewport = size;
    if (!viewportReady || previousCenter == null) {
      zoom = 1;
      final displayed = Size(imageWidth! * _baseScale, imageHeight! * _baseScale);
      offset = Offset(
        (viewport.width - displayed.width) / 2,
        (viewport.height - displayed.height) / 2,
      );
      viewportReady = true;
      return;
    }

    final scale = _pixelScale;
    offset = _clampOffset(Offset(
      viewport.width / 2 - previousCenter.dx * scale,
      viewport.height / 2 - previousCenter.dy * scale,
    ));
  }

  void _resetCrop() {
    if (imageWidth == null || imageHeight == null || viewport.isEmpty) return;
    setState(() {
      zoom = 1;
      final displayed = Size(imageWidth! * _baseScale, imageHeight! * _baseScale);
      offset = Offset(
        (viewport.width - displayed.width) / 2,
        (viewport.height - displayed.height) / 2,
      );
    });
  }

  void _setZoom(double value) {
    if (imageWidth == null || imageHeight == null || viewport.isEmpty) return;
    final nextZoom = value.clamp(1.0, maxZoom).toDouble();
    final center = Offset(viewport.width / 2, viewport.height / 2);
    final oldScale = _pixelScale;
    final imagePoint = Offset(
      (center.dx - offset.dx) / oldScale,
      (center.dy - offset.dy) / oldScale,
    );
    final nextScale = _baseScale * nextZoom;
    final candidate = Offset(
      center.dx - imagePoint.dx * nextScale,
      center.dy - imagePoint.dy * nextScale,
    );
    setState(() {
      zoom = nextZoom;
      offset = _clampOffset(candidate, forZoom: nextZoom);
    });
  }

  void _onScaleStart(ScaleStartDetails details) {
    gestureStartZoom = zoom;
    gestureStartOffset = offset;
    gestureStartFocal = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (imageWidth == null || imageHeight == null || viewport.isEmpty) return;
    final nextZoom = (gestureStartZoom * details.scale).clamp(1.0, maxZoom).toDouble();
    final startScale = _baseScale * gestureStartZoom;
    final imagePoint = Offset(
      (gestureStartFocal.dx - gestureStartOffset.dx) / startScale,
      (gestureStartFocal.dy - gestureStartOffset.dy) / startScale,
    );
    final nextScale = _baseScale * nextZoom;
    final candidate = Offset(
      details.localFocalPoint.dx - imagePoint.dx * nextScale,
      details.localFocalPoint.dy - imagePoint.dy * nextScale,
    );
    setState(() {
      zoom = nextZoom;
      offset = _clampOffset(candidate, forZoom: nextZoom);
    });
  }

  Rect? get _sourceCropRect {
    if (imageWidth == null || imageHeight == null || viewport.isEmpty) return null;
    final scale = _pixelScale;
    final left = (-offset.dx / scale).clamp(0.0, imageWidth!.toDouble()).toDouble();
    final top = (-offset.dy / scale).clamp(0.0, imageHeight!.toDouble()).toDouble();
    final width = (viewport.width / scale).clamp(1.0, imageWidth!.toDouble() - left).toDouble();
    final height = (viewport.height / scale).clamp(1.0, imageHeight!.toDouble() - top).toDouble();
    return Rect.fromLTWH(left, top, width, height);
  }

  Future<void> _cropAndPreview() async {
    if (processing) return;
    final crop = _sourceCropRect;
    if (crop == null) return;
    setState(() => processing = true);
    try {
      final croppedPath = await AdminMediaPicker.cropProductImage(
        sourcePath: widget.sourcePath,
        left: crop.left,
        top: crop.top,
        width: crop.width,
        height: crop.height,
      );
      if (!mounted || croppedPath == null || croppedPath.isEmpty) return;
      final approved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => GroceryProductImagePreviewScreen(imagePath: croppedPath),
        ),
      );
      if (approved == true && mounted) Navigator.pop(context, croppedPath);
    } on PlatformException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'CROP_INVALID' => 'تعذر تحديد منطقة القص. أعد ضبط الصورة وحاول مجددًا.',
        'CROP_FILE_NOT_FOUND' => 'ملف الصورة لم يعد متاحًا. اختر الصورة من جديد.',
        _ => 'تعذر قص الصورة. حاول مرة أخرى.',
      };
      showAdminSnack(context, message, error: true);
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تحديد صورة المنتج')),
      body: SafeArea(
        child: loadError != null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(loadError!)))
            : imageWidth == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      const Text(
                        'حرّك الصورة وكبّرها حتى يصبح الجزء المهم داخل الإطار. ما داخل الإطار هو الذي سيتم رفعه.',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final cropSize = Size(width, width / cropAspectRatio);
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            if (viewport != cropSize || !viewportReady) {
                              setState(() => _configureViewport(cropSize));
                            }
                          });
                          final displayed = _displayedSize;
                          return Center(
                            child: Container(
                              width: cropSize.width,
                              height: cropSize.height,
                              decoration: BoxDecoration(
                                color: AdminPalette.mediaBlack,
                                borderRadius: BorderRadius.circular(AdminRadius.medium),
                                border: Border.all(color: AdminPalette.gold, width: 2),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onScaleStart: _onScaleStart,
                                onScaleUpdate: _onScaleUpdate,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (viewportReady)
                                      Positioned(
                                        left: offset.dx,
                                        top: offset.dy,
                                        width: displayed.width,
                                        height: displayed.height,
                                        child: Image.file(
                                          File(widget.sourcePath),
                                          fit: BoxFit.fill,
                                          filterQuality: FilterQuality.high,
                                        ),
                                      ),
                                    const IgnorePointer(child: CustomPaint(painter: _CropGridPainter())),
                                    const Positioned(
                                      right: 10,
                                      bottom: 8,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: AdminPalette.mediaShade,
                                          borderRadius: BorderRadius.all(Radius.circular(999)),
                                        ),
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          child: Text(
                                            '1:1',
                                            style: TextStyle(color: AdminPalette.surface, fontWeight: FontWeight.w800, fontSize: 12),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          IconButton.filledTonal(
                            tooltip: 'تصغير',
                            onPressed: zoom <= 1 ? null : () => _setZoom(zoom - .25),
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          Expanded(
                            child: Slider(
                              value: zoom.clamp(1.0, maxZoom).toDouble(),
                              min: 1,
                              max: maxZoom,
                              divisions: 16,
                              label: '${zoom.toStringAsFixed(1)}×',
                              onChanged: _setZoom,
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'تكبير',
                            onPressed: zoom >= maxZoom ? null : () => _setZoom(zoom + .25),
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: processing ? null : _resetCrop,
                              icon: const Icon(Icons.restart_alt_rounded),
                              label: const Text('إعادة ضبط'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: processing ? null : _cropAndPreview,
                              icon: processing
                                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.crop_rounded),
                              label: Text(processing ? 'جارٍ القص...' : 'معاينة القص'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded, color: AdminPalette.emerald),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'بعد القص سنعرض لك شكل الصورة في بطاقة المنتج قبل الحفظ. الصورة الحالية لا تتغير إلا بعد اعتماد المعاينة وحفظ المنتج.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class GroceryProductImagePreviewScreen extends StatelessWidget {
  final String imagePath;

  const GroceryProductImagePreviewScreen({
    super.key,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    final image = File(imagePath);
    return Scaffold(
      appBar: AppBar(title: const Text('معاينة صورة المنتج')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text(
            'راجع شكل المنتج. إذا الجزء المهم انقصّ، ارجع وعدّل موضع القص قبل الاعتماد.',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          _previewCard(
            context,
            title: 'بطاقة المنتج',
            subtitle: 'الشكل الأساسي داخل دكان الحارة',
            aspectRatio: 1,
            image: image,
          ),
          const SizedBox(height: 14),
          _previewCard(
            context,
            title: 'عرض المنتج',
            subtitle: 'معاينة قريبة من عرض الصورة للمستخدم',
            aspectRatio: 1,
            image: image,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context, false),
                  icon: const Icon(Icons.crop_rounded),
                  label: const Text('تعديل القص'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('اعتماد الصورة'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required double aspectRatio,
    required File image,
  }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: aspectRatio,
            child: Image.file(
              image,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CropGridPainter extends CustomPainter {
  const _CropGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AdminPalette.surface.withValues(alpha: .45)
      ..strokeWidth = 1;
    for (final fraction in const [1 / 3, 2 / 3]) {
      canvas.drawLine(Offset(size.width * fraction, 0), Offset(size.width * fraction, size.height), paint);
      canvas.drawLine(Offset(0, size.height * fraction), Offset(size.width, size.height * fraction), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
