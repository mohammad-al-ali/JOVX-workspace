import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/media/admin_image_uploads.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/domain/ad_image_spec.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/ad_image_upload.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

void main() {
  // A picked picture must be previewed and confirmed before it is uploaded.
  test('every screen that uses the native picture picker goes through the shared flow', () {
    // A call: `pickImage()`, `widget.pickIcon()` or `(a ?? b.pickImage)()`.
    // Handing the picker to the flow as a value does not match.
    final call = RegExp(r'\bpick(Image|Icon|ProductImage|PartnerImage)\b\s*\)?\s*\(');
    final offenders = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = file.path.replaceAll(r'\', '/');
      // The picker itself.
      if (!path.endsWith('.dart') || path.contains('core/platform/')) continue;
      final source = file.readAsStringSync();
      if (call.hasMatch(source) && !source.contains('pickImageWithPreview')) offenders.add(path);
    }
    expect(offenders, isEmpty);
  });

  test('the ad picture keeps its ratio and size rules', () {
    final spec = adCampaignImage();
    expect(spec.maxBytes, AdImageSpec.maxBytes);
    expect(spec.crop!.aspectRatio, AdImageSpec.ratio);
    expect(spec.crop!.ratioLabel, AdImageSpec.ratioLabel);
  });

  test('uploads to the Spring backend are limited to what it takes', () {
    for (final spec in [
      AdminImageUploads.rewardProduct,
      AdminImageUploads.categoryIcon,
      AdminImageUploads.pointsBanner,
      AdminImageUploads.groceryProduct,
    ]) {
      expect(spec.maxBytes, serverImageMaxBytes);
    }
  });
}
