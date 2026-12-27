import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/media/member_image_uploads.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

void main() {
  // A picked picture must be previewed and confirmed before it is uploaded.
  test('every screen that calls the native picture picker goes through the shared flow', () {
    // A call, not handing the picker to the flow as a value.
    final call = RegExp(
      r'\b(pickImage|pickProductImageFile|pickJpegDataUri|captureJpegDataUri)\b\s*\)?\s*\(',
    );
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
