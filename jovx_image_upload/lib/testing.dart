/// Real picture files for widget tests: the preview refuses a file that is not there.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A 1x1 PNG.
final Uint8List testImageBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// Writes a picture named [name] into a new temporary directory and returns it.
/// Synchronous, so it can be called inside `testWidgets`.
File createTestPicture([String name = 'picture.png']) {
  final directory = Directory.systemTemp.createTempSync('jovx-image');
  return File('${directory.path}${Platform.pathSeparator}$name')..writeAsBytesSync(testImageBytes);
}
