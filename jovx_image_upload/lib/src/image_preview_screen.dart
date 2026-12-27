import 'package:flutter/material.dart';

import 'image_source.dart';
import 'image_upload_spec.dart';
import 'image_upload_strings.dart';

/// What the person chose on the preview.
enum ImagePreviewChoice { confirm, pickAnother, recrop }

/// Shows the picture the way members will see it, and asks before anything is
/// uploaded. Pops with an [ImagePreviewChoice], or null when backing out.
class ImagePreviewScreen extends StatefulWidget {
  const ImagePreviewScreen({
    super.key,
    required this.source,
    required this.spec,
    required this.confirmLabel,
  });

  final String source;
  final ImageUploadSpec spec;
  final String confirmLabel;

  @override
  State<ImagePreviewScreen> createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<ImagePreviewScreen> {
  late final _picture = ImageSource(widget.source);
  late final _provider = _picture.provider;
  late final _length = _picture.length;
  bool _broken = false;

  String? get _problem {
    final length = _length;
    final max = widget.spec.maxBytes;
    if (_broken || length == null || length <= 0) {
      return ImageUploadStrings.unreadable;
    }
    if (max != null && length > max) return ImageUploadStrings.tooLarge(max);
    return null;
  }

  Widget _image(BoxFit fit) => Image(
    image: _provider,
    fit: fit,
    errorBuilder: (_, _, _) {
      if (!_broken) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _broken = true);
        });
      }
      return const Center(child: Icon(Icons.broken_image_outlined, size: 40));
    },
  );

  /// The picture cut the way members' screens cut it.
  Widget _framed(double ratio) {
    final colors = Theme.of(context).colorScheme;
    final frame = AspectRatio(
      aspectRatio: ratio,
      child: ColoredBox(
        color: colors.surfaceContainerHighest,
        child: _image(BoxFit.cover),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 360 * (ratio < 1 ? ratio : 1.2)),
        child: widget.spec.circular
            ? ClipOval(child: frame)
            : ClipRRect(borderRadius: BorderRadius.circular(12), child: frame),
      ),
    );
  }

  /// Why the picture is refused, or its size.
  Widget _status(String? problem) {
    final theme = Theme.of(context);
    final length = _length;
    if (problem != null) {
      return Text(
        problem,
        key: const Key('image-preview-problem'),
        textAlign: TextAlign.center,
        style: TextStyle(color: theme.colorScheme.error),
      );
    }
    final note = widget.spec.note;
    return Text(
      [if (length != null) ImageUploadStrings.sizeOf(length), ?note].join('\n'),
      textAlign: TextAlign.center,
      style: theme.textTheme.bodySmall,
    );
  }

  Widget _caption(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
  );

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final ratio = spec.circular ? 1.0 : spec.crop?.aspectRatio ?? spec.displayRatio;
    final problem = _problem;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text(ImageUploadStrings.previewTitle)),
        body: SafeArea(
          child: ListView(
            key: const Key('image-preview'),
            padding: const EdgeInsets.all(16),
            children: [
              if (ratio != null) ...[
                _caption(ImageUploadStrings.asShown),
                _framed(ratio),
              ],
              // A cropped picture already has the frame's ratio.
              if (spec.crop == null) ...[
                if (ratio != null) const SizedBox(height: 16),
                _caption(ImageUploadStrings.wholePicture),
                SizedBox(height: ratio == null ? 360 : 220, child: _image(BoxFit.contain)),
              ],
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Outside the list, so a refused picture always says why.
                _status(problem),
                const SizedBox(height: 8),
                FilledButton.icon(
                  key: const Key('image-preview-confirm'),
                  onPressed: problem != null
                      ? null
                      : () => Navigator.pop(context, ImagePreviewChoice.confirm),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(widget.confirmLabel),
                ),
                if (spec.crop != null)
                  TextButton.icon(
                    key: const Key('image-preview-recrop'),
                    onPressed: () => Navigator.pop(context, ImagePreviewChoice.recrop),
                    icon: const Icon(Icons.crop_rounded),
                    label: const Text(ImageUploadStrings.recrop),
                  ),
                TextButton.icon(
                  key: const Key('image-preview-another'),
                  onPressed: () => Navigator.pop(context, ImagePreviewChoice.pickAnother),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text(ImageUploadStrings.pickAnother),
                ),
                TextButton(
                  key: const Key('image-preview-cancel'),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(ImageUploadStrings.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
