import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_member_directory_repository.dart';
import 'domain/member_directory.dart';

final memberDirectoryRepositoryProvider = Provider<MemberDirectoryRepository>(
  (ref) => ApiMemberDirectoryRepository(ref.watch(jovxApiProvider)),
);
