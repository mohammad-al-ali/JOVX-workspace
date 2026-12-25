import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_points_report_repository.dart';
import 'domain/points_report.dart';

final pointsReportRepositoryProvider = Provider<PointsReportRepository>(
  (ref) => ApiPointsReportRepository(ref.watch(jovxApiProvider)),
);
