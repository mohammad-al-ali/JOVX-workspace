import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/points_banner.dart';
import 'points_banner_strings.dart';

/// How a member sees the banner: picture, title and text on one card. Shows
/// the typed draft, so the staff member sees the result before saving.
class PointsBannerPreview extends StatelessWidget {
  final String title;
  final String text;
  final String? imageUrl;

  /// A picture on this device, shown instead of [imageUrl] when set.
  final String? imagePath;
  final bool willShow;

  /// Who would see it; named in the note under the card.
  final PointsBannerAudience? audience;

  const PointsBannerPreview({
    super.key,
    required this.title,
    required this.text,
    this.imageUrl,
    this.imagePath,
    required this.willShow,
    this.audience,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = (imageUrl ?? '').isNotEmpty || (imagePath ?? '').isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          PointsBannerStrings.previewTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Opacity(
          opacity: willShow ? 1 : 0.5,
          child: Card(
            key: const Key('points-banner-preview'),
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                if (hasImage)
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: imagePath != null && imagePath!.isNotEmpty
                        ? Image.file(File(imagePath!), fit: BoxFit.cover)
                        : Image.network(
                            imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.broken_image_outlined,
                              color: AdminPalette.muted,
                            ),
                          ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.trim().isEmpty
                              ? PointsBannerStrings.previewTitlePlaceholder
                              : title.trim(),
                          key: const Key('points-banner-preview-title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: title.trim().isEmpty
                                ? AdminPalette.muted
                                : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          text.trim().isEmpty
                              ? PointsBannerStrings.previewTextPlaceholder
                              : text.trim(),
                          key: const Key('points-banner-preview-text'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AdminPalette.muted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          willShow
              ? PointsBannerStrings.previewVisible(audience)
              : PointsBannerStrings.previewHidden,
          key: const Key('points-banner-preview-note'),
          style: const TextStyle(color: AdminPalette.muted, fontSize: 12),
        ),
      ],
    );
  }
}
