import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/ad_image_spec.dart';
import '../domain/sponsored_ads_admin.dart';
import 'sponsored_ad_texts.dart';

/// One campaign of the list: its picture at the ratio the member app shows,
/// then the title, where and until when, and what it was seen.
class AdCampaignCard extends StatelessWidget {
  const AdCampaignCard({
    super.key,
    required this.campaign,
    required this.now,
    required this.stats,
    required this.onTap,
  });

  final AdCampaign campaign;
  final DateTime now;
  final AdStats? stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(fontSize: 12, color: AdminPalette.muted);
    return Card(
      key: ValueKey('ad-campaign-${campaign.id}'),
      margin: const EdgeInsets.only(bottom: AdminSpace.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: AdImageSpec.ratio,
                  child: _picture(),
                ),
                PositionedDirectional(
                  top: AdminSpace.xs,
                  end: AdminSpace.xs,
                  child: AdPhasePill(campaign.phaseAt(now)),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AdminSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    campaign.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    '${adPlacesText(campaign.places)} · '
                    '${adWhenText(campaign, now)}',
                    style: muted,
                  ),
                  if (stats != null) Text(adStatsText(stats!), style: muted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _picture() {
    const empty = ColoredBox(
      color: AdminPalette.softGray,
      child: Icon(Icons.image_outlined, color: AdminPalette.muted, size: 32),
    );
    if (campaign.imageUrl.isEmpty) return empty;
    return Image.network(
      campaign.imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => empty,
    );
  }
}
