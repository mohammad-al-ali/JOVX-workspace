import 'package:geolocator/geolocator.dart';

import 'notification_push_service.dart';

/// What the notifications page needs from the phone's notification permission.
/// A test replaces it.
abstract interface class NotificationPermissionGateway {
  /// Whether the phone lets the app show notifications; null when that cannot
  /// be asked (push is off or unsupported here), and then nothing is offered.
  Future<bool?> isAllowed();

  /// Asks the phone's permission prompt, and registers this phone when it is
  /// granted. The prompt may not show any more (refused before).
  Future<void> request();

  /// Opens the phone's settings page of this app; false when it cannot.
  Future<bool> openSettings();
}

/// The phone's own permission, through the push service.
class PushNotificationPermissionGateway implements NotificationPermissionGateway {
  const PushNotificationPermissionGateway();

  @override
  Future<bool?> isAllowed() => JovxNotificationPushService.instance.notificationsAllowed();

  @override
  Future<void> request() async {
    await JovxNotificationPushService.instance.requestPermissionAndRegister();
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }
}
