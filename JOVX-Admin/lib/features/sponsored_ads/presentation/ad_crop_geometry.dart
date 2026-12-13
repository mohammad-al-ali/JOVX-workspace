import 'dart:math' as math;
import 'dart:ui';

/// Pan and zoom of a picture behind a fixed crop frame, and the rectangle of
/// the original it covers. Pure maths so it can be tested without a screen.
class AdCropGeometry {
  static const maxZoom = 5.0;

  final int imageWidth;
  final int imageHeight;
  final Size viewport;

  /// 1 shows the picture just covering the frame.
  final double zoom;

  /// Top left of the picture inside the frame, in frame pixels.
  final Offset offset;

  const AdCropGeometry._({
    required this.imageWidth,
    required this.imageHeight,
    required this.viewport,
    required this.zoom,
    required this.offset,
  });

  /// Centred, at zoom 1.
  factory AdCropGeometry.initial({
    required int imageWidth,
    required int imageHeight,
    required Size viewport,
  }) {
    final base = _base(imageWidth, imageHeight, viewport);
    return AdCropGeometry._(
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      viewport: viewport,
      zoom: 1,
      offset: Offset(
        (viewport.width - imageWidth * base) / 2,
        (viewport.height - imageHeight * base) / 2,
      ),
    );
  }

  static double _base(int w, int h, Size viewport) =>
      math.max(viewport.width / w, viewport.height / h);

  double get _scale => _base(imageWidth, imageHeight, viewport) * zoom;

  /// The picture's size on screen.
  Size get displayed => Size(imageWidth * _scale, imageHeight * _scale);

  /// A new zoom and offset that keep the point under [focal] in place;
  /// [startZoom] and [startOffset] are those when the gesture began.
  AdCropGeometry zoomedAround(
    Offset focal, {
    required double toZoom,
    required double startZoom,
    required Offset startOffset,
    Offset? focalNow,
  }) {
    final base = _base(imageWidth, imageHeight, viewport);
    final next = toZoom.clamp(1.0, maxZoom).toDouble();
    final point = Offset(
      (focal.dx - startOffset.dx) / (base * startZoom),
      (focal.dy - startOffset.dy) / (base * startZoom),
    );
    final target = focalNow ?? focal;
    return _with(
      next,
      Offset(target.dx - point.dx * base * next, target.dy - point.dy * base * next),
    );
  }

  AdCropGeometry zoomedTo(double value) => zoomedAround(
    viewport.center(Offset.zero),
    toZoom: value,
    startZoom: zoom,
    startOffset: offset,
  );

  AdCropGeometry _with(double zoom, Offset candidate) {
    final base = _base(imageWidth, imageHeight, viewport);
    final w = imageWidth * base * zoom;
    final h = imageHeight * base * zoom;
    return AdCropGeometry._(
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      viewport: viewport,
      zoom: zoom,
      offset: Offset(
        candidate.dx.clamp(math.min(0.0, viewport.width - w), 0.0).toDouble(),
        candidate.dy.clamp(math.min(0.0, viewport.height - h), 0.0).toDouble(),
      ),
    );
  }

  /// Same zoom, moved by [delta] on screen.
  AdCropGeometry panned(Offset delta) => _with(zoom, offset + delta);

  /// What the frame shows, in pixels of the original picture.
  Rect get sourceRect {
    final scale = _scale;
    final left = (-offset.dx / scale).clamp(0.0, imageWidth.toDouble()).toDouble();
    final top = (-offset.dy / scale).clamp(0.0, imageHeight.toDouble()).toDouble();
    final width = math.max(1.0, math.min(viewport.width / scale, imageWidth - left));
    final height = math.max(1.0, math.min(viewport.height / scale, imageHeight - top));
    return Rect.fromLTWH(left, top, width, height);
  }
}
