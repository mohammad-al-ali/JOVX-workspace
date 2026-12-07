import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_partners_list_repository.dart';
import 'domain/partners_list.dart';

final partnersListRepositoryProvider = Provider<PartnersListRepository>(
  (ref) => ApiPartnersListRepository(ref.watch(jovxApiProvider)),
);
