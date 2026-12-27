import 'package:flutter/widgets.dart';

/// Largest picture the Spring backend takes (`ImageProcessor.MAX_BYTES`).
const serverImageMaxBytes = 2 * 1024 * 1024;

/// Cuts [rect] (in pixels of the picture) out of [sourcePath] and answers the
/// new file's path. The output size is the app's rule for that picture kind.
typedef ImageCropper =
    Future<String?> Function({required String sourcePath, required Rect rect});

/// Replaces the whole crop screen; widget tests use it.
typedef ImageCropStep =
    Future<String?> Function(BuildContext context, String sourcePath);

/// A fixed ratio the picture must be cut to before it can be confirmed.
class ImageCropSpec {
  const ImageCropSpec({
    required this.aspectRatio,
    required this.ratioLabel,
    required this.crop,
    this.step,
  });

  /// Width over height of the crop frame.
  final double aspectRatio;

  /// The ratio as shown on the frame, such as "16:7".
  final String ratioLabel;

  final ImageCropper crop;

  /// Null opens the shared crop screen.
  final ImageCropStep? step;
}

/// The rules and the look of one kind of picture.
class ImageUploadSpec {
  const ImageUploadSpec({
    this.maxBytes = serverImageMaxBytes,
    this.displayRatio,
    this.circular = false,
    this.crop,
    this.note,
  });

  /// A larger file cannot be confirmed; null when the limit is not known.
  final int? maxBytes;

  /// Width over height of the frame members see the picture in; null when the
  /// picture is shown whole.
  final double? displayRatio;

  /// Members see it in a circle (the account picture).
  final bool circular;

  final ImageCropSpec? crop;

  /// A line under the preview, such as what happens after confirming.
  final String? note;
}
