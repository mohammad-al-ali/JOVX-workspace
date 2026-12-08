import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_membership_sale_repository.dart';
import 'domain/membership_sale.dart';

final membershipSaleRepositoryProvider = Provider<MembershipSaleRepository>(
  (ref) => ApiMembershipSaleRepository(ref.watch(jovxApiProvider)),
);
