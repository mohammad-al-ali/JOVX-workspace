import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import '../data/api_renewal_request_repository.dart';
import '../domain/renewal_request.dart';

final renewalRequestRepositoryProvider = Provider<RenewalRequestRepository>(
  (ref) => ApiRenewalRequestRepository(ref.watch(jovxApiProvider)),
);
