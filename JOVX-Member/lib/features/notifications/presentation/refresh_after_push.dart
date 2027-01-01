import 'package:flutter/widgets.dart';

import '../services/notification_push_service.dart';

/// A screen that reads its data again when a push arrives and when the app is back on
/// screen (a push received in the background tells the app nothing), so an open screen
/// never disagrees with the notice.
mixin RefreshAfterPush<T extends StatefulWidget> on State<T> {
  final _incoming = JovxNotificationPushService.instance.incomingRevision;
  late final AppLifecycleListener _lifecycle;

  void refreshAfterPush();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: refreshAfterPush);
    _incoming.addListener(refreshAfterPush);
  }

  @override
  void dispose() {
    _incoming.removeListener(refreshAfterPush);
    _lifecycle.dispose();
    super.dispose();
  }
}
