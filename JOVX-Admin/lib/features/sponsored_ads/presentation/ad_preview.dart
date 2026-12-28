import 'package:flutter/material.dart';

import 'ad_image_strings.dart';

/// What the member app's `SponsoredAdBanner` draws over the picture: the "ad"
/// mark and the title on a dark band. Laid over the chosen picture, so the
/// preview is the banner itself.
class AdBannerMarks extends StatelessWidget {
  const AdBannerMarks({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      fit: StackFit.expand,
      children: [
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
  );
}
