import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_admin_messages_repository.dart';
import 'domain/admin_messages.dart';

final adminMessagesRepositoryProvider = Provider<AdminMessagesRepository>(
  (ref) => ApiAdminMessagesRepository(ref.watch(jovxApiProvider)),
);
