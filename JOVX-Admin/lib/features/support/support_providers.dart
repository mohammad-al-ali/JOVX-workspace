import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_admin_support_repository.dart';
import 'domain/support.dart';

// Composition root of the feature: the only place that knows the data layer.
// Presentation depends on the domain interface this provider exposes.

final adminSupportRepositoryProvider = Provider<AdminSupportRepository>(
  (ref) => ApiAdminSupportRepository(api: ref.watch(jovxApiProvider)),
);
