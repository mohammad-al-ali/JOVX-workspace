import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_partner_store_repository.dart';
import 'domain/partner_store.dart';

final partnerStoreRepositoryProvider = Provider<PartnerStoreRepository>(
  (ref) => ApiPartnerStoreRepository(ref.watch(jovxApiProvider)),
);
