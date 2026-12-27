import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';
import 'package:jovx_image_upload/testing.dart';

/// A screen with one button that runs the flow and keeps what it answered.
class _Caller {
  _Caller(this.picks, {this.spec = const ImageUploadSpec()});

  /// What the picker answers, one per call.
  final List<String?> picks;
  final ImageUploadSpec spec;
  int pickCount = 0;
  ConfirmedImage? result;
  bool finished = false;

  Future<void> open(WidgetTester tester, {String? source}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await pickImageWithPreview(
                context,
                pick: () async => picks[pickCount++],
                spec: spec,
                confirmLabel: ImageUploadStrings.upload,
                source: source,
              );
              finished = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

bool _confirmEnabled(WidgetTester tester) =>
    tester
        .widget<ButtonStyleButton>(find.byKey(const Key('image-preview-confirm')))
        .onPressed !=
    null;

void main() {
  final first = createTestPicture('first.png').path;
  final second = createTestPicture('second.png').path;

  group('pickImageWithPreview', () {
    testWidgets('shows the picture and answers it only once confirmed', (tester) async {
      final caller = _Caller([first]);
      await caller.open(tester);

      expect(find.byKey(const Key('image-preview')), findsOneWidget);
      expect(find.text(ImageUploadStrings.upload), findsOneWidget);
      expect(caller.finished, isFalse);

      await _tap(tester, 'image-preview-confirm');
      expect(caller.result?.value, first);
      expect(caller.result?.source, first);
    });

    testWidgets('cancel answers nothing', (tester) async {
      final caller = _Caller([first]);
      await caller.open(tester);
      await _tap(tester, 'image-preview-cancel');
      expect(caller.finished, isTrue);
      expect(caller.result, isNull);
    });

    testWidgets('a cancelled picker shows no preview', (tester) async {
      final caller = _Caller([null]);
      await caller.open(tester);
      expect(find.byKey(const Key('image-preview')), findsNothing);
      expect(caller.finished, isTrue);
      expect(caller.result, isNull);
    });

    testWidgets('another picture replaces the one on screen', (tester) async {
      final caller = _Caller([first, second]);
      await caller.open(tester);
      await _tap(tester, 'image-preview-another');
      await _tap(tester, 'image-preview-confirm');
      expect(caller.result?.value, second);
    });

    testWidgets('a cancelled second pick keeps the first picture', (tester) async {
      final caller = _Caller([first, null]);
      await caller.open(tester);
      await _tap(tester, 'image-preview-another');
      await _tap(tester, 'image-preview-confirm');
      expect(caller.result?.value, first);
    });

    testWidgets('a picture over the limit cannot be confirmed', (tester) async {
      final caller = _Caller([first], spec: const ImageUploadSpec(maxBytes: 10));
      await caller.open(tester);
      expect(find.text(ImageUploadStrings.tooLarge(10)), findsOneWidget);
      expect(_confirmEnabled(tester), isFalse);
    });

    testWidgets('a missing file cannot be confirmed', (tester) async {
      final caller = _Caller(['$first.gone']);
      await caller.open(tester);
      expect(find.text(ImageUploadStrings.unreadable), findsOneWidget);
      expect(_confirmEnabled(tester), isFalse);
    });

    testWidgets('a data address is previewed and measured like a file', (tester) async {
      final data = 'data:image/png;base64,${base64Encode(testImageBytes)}';
      final caller = _Caller([data], spec: const ImageUploadSpec(circular: true));
      await caller.open(tester);
      expect(find.byType(ClipOval), findsOneWidget);
      expect(find.text(ImageUploadStrings.sizeOf(testImageBytes.length)), findsOneWidget);
      await _tap(tester, 'image-preview-confirm');
      expect(caller.result?.value, data);
    });

    testWidgets('a fixed ratio is cropped before the preview, and can be cut again', (tester) async {
      var crops = 0;
      final caller = _Caller(
        [first],
        spec: ImageUploadSpec(
          crop: ImageCropSpec(
            aspectRatio: 1,
            ratioLabel: '1:1',
            crop: ({required sourcePath, required rect}) async => null,
            step: (_, source) async {
              expect(source, first);
              crops++;
              return second;
            },
          ),
        ),
      );
      await caller.open(tester);
      expect(crops, 1);
      expect(find.text(ImageUploadStrings.wholePicture), findsNothing);

      await _tap(tester, 'image-preview-recrop');
      expect(crops, 2);
      await _tap(tester, 'image-preview-confirm');
      expect(caller.result?.value, second);
      expect(caller.result?.source, first);
    });

    testWidgets('backing out of the crop answers nothing', (tester) async {
      final caller = _Caller(
        [first],
        spec: ImageUploadSpec(
          crop: ImageCropSpec(
            aspectRatio: 1,
            ratioLabel: '1:1',
            crop: ({required sourcePath, required rect}) async => null,
            step: (_, _) async => null,
          ),
        ),
      );
      await caller.open(tester);
      expect(find.byKey(const Key('image-preview')), findsNothing);
      expect(caller.result, isNull);
    });

    testWidgets('a given source is used without asking the picker', (tester) async {
      final caller = _Caller([]);
      await caller.open(tester, source: first);
      await _tap(tester, 'image-preview-confirm');
      expect(caller.pickCount, 0);
      expect(caller.result?.value, first);
    });
  });

  testWidgets('the thumbnail opens the whole picture', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: PickedImageThumbnail(source: first))),
    );
    await tester.tap(find.byType(PickedImageThumbnail));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.text(ImageUploadStrings.close));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });

}
