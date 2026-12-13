import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/ad_image_spec.dart';
import '../domain/sponsored_ads_admin.dart';
import 'ad_image_strings.dart';

/// How the ad will look in the member app, once per chosen place: the same
/// full-width picture with the "ad" mark and the title on a dark band as the
/// member app's `SponsoredAdBanner`, at the ratio of that place.
class AdPreviewList extends StatelessWidget {
  final Set<AdPlace> places;
  final String title;
  final String subtitle;

  /// A cropped file not uploaded yet; wins over [savedUrl].
  final String pickedPath;
  final String savedUrl;

  const AdPreviewList({
    super.key,
    required this.places,
    required this.title,
    required this.subtitle,
    required this.pickedPath,
    required this.savedUrl,
  });

  @override
  Widget build(BuildContext context) {
    final chosen = [
      for (final place in AdPlace.values)
        if (places.contains(place)) place,
    ];
    return Column(
      key: const Key('ad-preview'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 12, bottom: 6),
          child: Text(
            AdImageStrings.previewTitle,
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        if (chosen.isEmpty)
          const Text(
            AdImageStrings.previewNone,
            key: Key('ad-preview-none'),
            style: TextStyle(color: AdminPalette.muted),
          ),
        for (final place in chosen)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.label,
                  style: const TextStyle(color: AdminPalette.muted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                AdPreviewBanner(
                  key: ValueKey('ad-preview-${place.wire}'),
                  ratio: AdImageSpec.ratioOf(place),
                  title: title,
                  subtitle: subtitle,
                  pickedPath: pickedPath,
                  savedUrl: savedUrl,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class AdPreviewBanner extends StatelessWidget {
  final double ratio;
  final String title;
  final String subtitle;
  final String pickedPath;
  final String savedUrl;

  const AdPreviewBanner({
    super.key,
    required this.ratio,
    required this.title,
    required this.subtitle,
    required this.pickedPath,
    required this.savedUrl,
  });

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: ratio,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: ColoredBox(
        color: const Color(0xFFC9F1E6),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _picture(),
            PositionedDirectional(
              top: 10,
              start: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0x990D1110),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  AdImageStrings.adMark,
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: Container(
                color: const Color(0x8C0D1110),
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title.trim().isEmpty
                          ? AdImageStrings.previewTitlePlaceholder
                          : title.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle.trim().isNotEmpty)
                      Text(
                        subtitle.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _picture() {
    if (pickedPath.isNotEmpty) {
      return Image.file(
        File(pickedPath),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _NoPicture(),
      );
    }
    if (savedUrl.isNotEmpty) {
      return Image.network(
        savedUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _NoPicture(),
      );
    }
    return const _NoPicture();
  }
}

class _NoPicture extends StatelessWidget {
  const _NoPicture();

  @override
  Widget build(BuildContext context) => const Center(
    child: Text(
      AdImageStrings.previewNoImage,
      style: TextStyle(color: AdminPalette.forest),
    ),
  );
}
