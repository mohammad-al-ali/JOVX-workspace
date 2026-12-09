import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_partner_registration_repository.dart';
import 'domain/partner_registration.dart';

final partnerRegistrationRepositoryProvider = Provider<PartnerRegistrationRepository>(
  (ref) => ApiPartnerRegistrationRepository(ref.watch(jovxApiProvider)),
);
