import 'package:flutter/widgets.dart';

import 'admin_push_service.dart';

/// A page that reads its data again when an alert arrives and when the app is back on
/// screen (an alert received in the background tells the app nothing), so an open list
/// never disagrees with the alert.
mixin RefreshAfterPush<T extends StatefulWidget> on State<T> {
  final _incoming = AdminPushService.instance.incomingRevision;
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
