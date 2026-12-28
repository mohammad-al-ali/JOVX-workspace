import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/media/member_image_uploads.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

void main() {
  test('every picture is limited to what the backend takes', () {
    for (final spec in [
      MemberImageUploads.avatar,
      MemberImageUploads.storeLogo,
      MemberImageUploads.partnerProduct,
    ]) {
      expect(spec.maxBytes, serverImageMaxBytes);
    }
  });
}
