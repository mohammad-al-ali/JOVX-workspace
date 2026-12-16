import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_partner_contact_phone_repository.dart';
import 'domain/partner_contact_phone.dart';

final partnerContactPhoneRepositoryProvider = Provider<PartnerContactPhoneRepository>(
  (ref) => ApiPartnerContactPhoneRepository(ref.watch(jovxApiProvider)),
);
