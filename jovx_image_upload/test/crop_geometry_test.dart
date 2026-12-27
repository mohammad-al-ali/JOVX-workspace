import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart' show Key, MaterialApp;
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';
import 'package:jovx_image_upload/testing.dart';

void main() {
  group('CropGeometry', () {
    const frame = Size(320, 140);

    test('starts centred and covers the frame', () {
      final g = CropGeometry.initial(imageWidth: 1000, imageHeight: 1000, viewport: frame);
      expect(g.displayed.width, 320);
      expect(g.displayed.height, 320);
      expect(g.offset, const Offset(0, -90));
      final rect = g.sourceRect;
      expect(rect.width, closeTo(1000, 1e-6));
      expect(rect.height, closeTo(437.5, 1e-6));
      expect(rect.width / rect.height, closeTo(frame.width / frame.height, 1e-6));
    });

    test('never lets the picture leave a gap and keeps the ratio when zoomed', () {
      var g = CropGeometry.initial(imageWidth: 2000, imageHeight: 800, viewport: frame);
      g = g.zoomedTo(3).panned(const Offset(5000, 5000));
      expect(g.offset, const Offset(0, 0));
      final rect = g.sourceRect;
      expect(rect.left, 0);
      expect(rect.top, 0);
      expect(rect.width / rect.height, closeTo(frame.width / frame.height, 1e-6));
      g = g.panned(const Offset(-99999, -99999));
      expect(g.sourceRect.right, closeTo(2000, 1e-6));
      expect(g.sourceRect.bottom, closeTo(800, 1e-6));
    });

    test('zoom is limited to 1..maxZoom', () {
      final g = CropGeometry.initial(imageWidth: 1000, imageHeight: 500, viewport: frame);
      expect(g.zoomedTo(99).zoom, CropGeometry.maxZoom);
      expect(g.zoomedTo(0.2).zoom, 1);
    });
  });

  testWidgets('the crop screen hands the framed part to the cropper', (tester) async {
    // A picture large enough for the frame to cut something off it.
    final path = createTestPicture().path;
    await tester.runAsync(() async {
      final recorder = PictureRecorder();
      Canvas(recorder).drawPaint(Paint());
      final image = await recorder.endRecording().toImage(40, 40);
      final png = await image.toByteData(format: ImageByteFormat.png);
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
    });
    Rect? asked;
    await tester.pumpWidget(
      MaterialApp(
        home: ImageCropScreen(
          sourcePath: path,
          crop: ImageCropSpec(
            aspectRatio: 2,
            ratioLabel: '2:1',
            crop: ({required sourcePath, required rect}) async {
              asked = rect;
              return null;
            },
          ),
        ),
      ),
    );
    // Reading the picture's size is real work outside the test's fake clock.
    for (var i = 0; i < 20 && find.text('2:1').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    expect(find.text('2:1'), findsOneWidget);

    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('image-crop-done')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('image-crop-done')));
    await tester.pump();
    expect(asked, isNotNull);
    expect(asked!.width, closeTo(40, 1e-6));
    expect(asked!.height, closeTo(20, 1e-6));
  });
}
