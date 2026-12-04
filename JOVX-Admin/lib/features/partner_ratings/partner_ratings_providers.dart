import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'domain/partner_ratings.dart';

// Composition root of the feature. Presentation depends only on the domain interface it exposes.

/// The ratings repository. The API-backed implementation (`data/`) is wired here once the
/// generated client has the endpoints; until then tests override it with a fake.
final adminPartnerRatingsRepositoryProvider = Provider<AdminPartnerRatingsRepository>(
  (ref) => throw UnimplementedError('adminPartnerRatingsRepositoryProvider has no implementation yet'),
);
