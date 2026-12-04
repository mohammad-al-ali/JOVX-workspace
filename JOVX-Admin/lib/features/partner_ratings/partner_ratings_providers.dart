import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_admin_partner_ratings_repository.dart';
import 'domain/partner_ratings.dart';

// Composition root of the feature: the only place that knows the data layer.
// Presentation depends on the domain interface this provider exposes.

final adminPartnerRatingsRepositoryProvider = Provider<AdminPartnerRatingsRepository>(
  (ref) => ApiAdminPartnerRatingsRepository(api: ref.watch(jovxApiProvider)),
);
