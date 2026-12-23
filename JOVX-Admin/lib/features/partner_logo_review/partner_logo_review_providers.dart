import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_logo_review_repository.dart';
import 'domain/partner_logo_review.dart';

final logoReviewRepositoryProvider = Provider<LogoReviewRepository>(
  (ref) => ApiLogoReviewRepository(ref.watch(jovxApiProvider)),
);
