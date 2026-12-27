import 'package:flutter/material.dart';

import 'image_crop_screen.dart';
import 'image_preview_screen.dart';
import 'image_upload_spec.dart';

/// A picture the person saw and agreed to.
class ConfirmedImage {
  const ConfirmedImage({required this.value, required this.source});

  /// What to upload: a file path, or a `data:` address when the picker answers one.
  final String value;

  /// What was picked; differs from [value] after a crop.
  final String source;
}

/// The one way a picture is chosen for upload: pick, crop when [spec] has a
/// ratio, preview, confirm. Answers null when the person backs out.
///
/// [pick] is the app's native picker; its errors reach the caller. [source]
/// skips the first pick, to cut an already picked picture again.
Future<ConfirmedImage?> pickImageWithPreview(
  BuildContext context, {
  required Future<String?> Function() pick,
  required ImageUploadSpec spec,
  required String confirmLabel,
  String? source,
}) async {
  final navigator = Navigator.of(context);
  final first = source ?? await pick();
  if (first == null || first.isEmpty) return null;
  var picked = first;

  final crop = spec.crop;
  String? value;
  while (navigator.mounted) {
    if (value == null) {
      final step = crop?.step;
      if (crop == null) {
        value = picked;
      } else if (step != null) {
        if (!context.mounted) return null;
        value = await step(context, picked);
      } else {
        final sourcePath = picked;
        value = await navigator.push<String>(
          MaterialPageRoute(
            builder: (_) => ImageCropScreen(sourcePath: sourcePath, crop: crop),
          ),
        );
      }
      if (value == null || value.isEmpty || !navigator.mounted) return null;
    }
    final shown = value;
    final choice = await navigator.push<ImagePreviewChoice>(
      MaterialPageRoute(
        builder: (_) => ImagePreviewScreen(source: shown, spec: spec, confirmLabel: confirmLabel),
      ),
    );
    switch (choice) {
      case ImagePreviewChoice.confirm:
        return ConfirmedImage(value: shown, source: picked);
      case ImagePreviewChoice.recrop:
        value = null;
      case ImagePreviewChoice.pickAnother:
        // A cancelled second pick keeps the picture already on screen.
        final next = await pick();
        if (next != null && next.isNotEmpty) {
          picked = next;
          value = null;
        }
      case null:
        return null;
    }
  }
  return null;
}
