import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/admin_auth_repository.dart';

/// Staff sign-in on the Spring API. Override in tests.
final adminAuthRepositoryProvider = Provider<AdminAuthRepository>(
  (ref) => ApiAdminAuthRepository(
    api: ref.watch(jovxApiProvider),
    tokens: ref.watch(tokenStoreProvider),
  ),
);
