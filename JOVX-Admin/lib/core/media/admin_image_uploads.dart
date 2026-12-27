import 'dart:ui';

import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../platform/admin_media_picker.dart';

/// The rules and the look of every picture Admin uploads. Ad campaigns declare
/// theirs beside their own image rules (`features/sponsored_ads`).
abstract final class AdminImageUploads {
  /// Members see it square in the points store.
  static const rewardProduct = ImageUploadSpec(displayRatio: 1);

  static const categoryIcon = ImageUploadSpec(displayRatio: 1);

  static const pointsBanner = ImageUploadSpec(displayRatio: 16 / 9);

  /// Members see store products on a 4:3 card. Still uploaded to the legacy
  /// backend, whose size limit is not known here.
  static const storeProduct = ImageUploadSpec(maxBytes: null, displayRatio: 4 / 3);

  /// A picture for the old ad campaigns; legacy backend, shown as it is.
  static const legacyAd = ImageUploadSpec(maxBytes: null);

  /// Cut to a square before it can be confirmed.
  static const groceryProduct = ImageUploadSpec(
    crop: ImageCropSpec(aspectRatio: 1, ratioLabel: '1:1', crop: _cropGroceryProduct),
  );

  static Future<String?> _cropGroceryProduct({
    required String sourcePath,
    required Rect rect,
  }) => AdminMediaPicker.cropProductImage(
    sourcePath: sourcePath,
    left: rect.left,
    top: rect.top,
    width: rect.width,
    height: rect.height,
  );
}
