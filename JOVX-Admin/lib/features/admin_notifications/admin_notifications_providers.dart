import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_admin_notifications_repository.dart';
import 'domain/admin_notifications.dart';

final adminNotificationsRepositoryProvider =
    Provider<AdminNotificationsRepository>(
      (ref) => ApiAdminNotificationsRepository(ref.watch(jovxApiProvider)),
    );
