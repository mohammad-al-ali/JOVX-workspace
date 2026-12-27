import 'package:flutter/material.dart';

import 'image_source.dart';
import 'image_upload_strings.dart';

/// A confirmed picture that waits for the form to be saved. Tapping it shows
/// the whole picture again.
class PickedImageThumbnail extends StatelessWidget {
  const PickedImageThumbnail({super.key, required this.source, this.size = 72});

  final String source;
  final double size;

  @override
  Widget build(BuildContext context) {
    final provider = ImageSource(source).provider;
    Widget broken(BuildContext _, Object _, StackTrace? _) =>
        const Icon(Icons.broken_image_outlined);
    return InkWell(
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: InteractiveViewer(
                  child: Image(image: provider, fit: BoxFit.contain, errorBuilder: broken),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(ImageUploadStrings.close),
              ),
            ],
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image(
          image: provider,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: broken,
        ),
      ),
    );
  }
}
