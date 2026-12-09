import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../domain/partner_ratings_repository.dart';

/// The server's ratings page (public list and the partner's own list share it)
/// as the app's model. Times are shown in the phone's zone.
PartnerRatingsPage partnerRatingsPageFrom(spring.PartnerRatingPage page) => PartnerRatingsPage(
      summary: PartnerRatingSummary(
        average: page.average?.toDouble(),
        count: page.count,
        distribution: {for (final entry in page.distribution) entry.stars: entry.count},
      ),
      items: [
        for (final item in page.items)
          PartnerRatingItem(
            memberName: item.memberName,
            stars: item.stars,
            reasonLabel: item.reasonLabel,
            updatedAt: item.updatedAt.toLocal(),
          ),
      ],
    );
