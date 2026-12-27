import 'dart:ui';

import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../../core/platform/admin_media_picker.dart';
import '../domain/ad_image_spec.dart';

/// The campaign picture for the shared upload flow, with [AdImageSpec]'s ratio,
/// output size and size limit. [cropStep] replaces the crop screen in tests.
ImageUploadSpec adCampaignImage({ImageCropStep? cropStep}) => ImageUploadSpec(
  maxBytes: AdImageSpec.maxBytes,
  crop: ImageCropSpec(
    aspectRatio: AdImageSpec.ratio,
    ratioLabel: AdImageSpec.ratioLabel,
    crop: _crop,
    step: cropStep,
  ),
);

Future<String?> _crop({required String sourcePath, required Rect rect}) =>
    AdminMediaPicker.cropAdImage(
      sourcePath: sourcePath,
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      outputWidth: AdImageSpec.outputWidth,
      outputHeight: AdImageSpec.outputHeight,
    );
