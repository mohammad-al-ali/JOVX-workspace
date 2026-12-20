import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import '../data/api_points_store_repository.dart';
import '../domain/points_store.dart';

final pointsStoreRepositoryProvider = Provider<PointsStoreRepository>(
  (ref) => ApiPointsStoreRepository(ref.watch(jovxApiProvider)),
);
