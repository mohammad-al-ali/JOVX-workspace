import 'package:flutter/material.dart';

import '../domain/points_banner.dart';
import 'points_banner_controller.dart';
import 'points_banner_strings.dart';

/// Who sees the banner while it is switched on. Hidden while the server does
/// not know audiences yet: a choice it would ignore must not be offered.
class PointsBannerAudienceSection extends StatelessWidget {
  final PointsBannerController controller;

  const PointsBannerAudienceSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final chosen = controller.audience;
    if (chosen == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            PointsBannerStrings.audienceTitle,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final audience in PointsBannerAudience.values)
                ChoiceChip(
                  key: Key('points-banner-audience-${audience.name}'),
                  label: Text(PointsBannerStrings.audienceName(audience)),
                  selected: audience == chosen,
                  onSelected: controller.busy
                      ? null
                      : (_) => controller.setAudience(audience),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
