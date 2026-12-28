import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/media/admin_image_uploads.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/domain/ad_image_spec.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/ad_image_upload.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

void main() {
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
      AdminImageUploads.groceryProduct,
    ]) {
      expect(spec.maxBytes, serverImageMaxBytes);
    }
  });
}
