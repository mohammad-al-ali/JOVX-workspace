import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import 'points_banner_controller.dart';
import 'points_banner_strings.dart';

/// Pick / replace / remove of the banner picture. Each action goes to the
/// server at once; the preview above shows the result.
class PointsBannerImageSection extends StatelessWidget {
  final PointsBannerController controller;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const PointsBannerImageSection({
    super.key,
    required this.controller,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = controller.banner?.hasImage ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          PointsBannerStrings.imageTitle,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        const Text(
          PointsBannerStrings.imageRequirements,
          style: TextStyle(color: AdminPalette.muted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.tonalIcon(
              key: const Key('points-banner-image-pick'),
              onPressed: controller.busy ? null : onPick,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                hasImage
                    ? PointsBannerStrings.replaceImage
                    : PointsBannerStrings.pickImage,
              ),
            ),
            if (hasImage)
              TextButton.icon(
                key: const Key('points-banner-image-remove'),
                onPressed: controller.busy ? null : onRemove,
                icon: const Icon(Icons.delete_outline),
                label: const Text(PointsBannerStrings.removeImage),
              ),
            if (controller.imageBusy)
              const SizedBox(
                key: Key('points-banner-image-busy'),
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
      ],
    );
  }
}
