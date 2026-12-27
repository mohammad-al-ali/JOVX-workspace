import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_partner_file_repository.dart';
import 'domain/partner_file.dart';

final partnerFileRepositoryProvider = Provider<PartnerFileRepository>(
  (ref) => ApiPartnerFileRepository(ref.watch(jovxApiProvider)),
);
