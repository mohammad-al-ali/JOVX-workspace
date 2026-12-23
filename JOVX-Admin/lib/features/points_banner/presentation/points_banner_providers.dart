import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_providers.dart';
import '../data/api_points_banner_repository.dart';
import '../domain/points_banner.dart';

final pointsBannerRepositoryProvider = Provider<PointsBannerRepository>(
  (ref) => ApiPointsBannerRepository(
    ref.watch(jovxApiProvider),
    baseUrl: ApiConfig.baseUrl,
  ),
);
