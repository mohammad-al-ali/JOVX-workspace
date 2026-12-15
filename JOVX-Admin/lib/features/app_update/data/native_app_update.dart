import 'package:flutter/services.dart';

/// The Android side of in-app updates (`AppUpdateVerifier` and `AppUpdateInstaller` in the
/// Android project), reached over the `jovx/app_update` channel.
final class NativeAppUpdate {
  const NativeAppUpdate([this._channel = const MethodChannel('jovx/app_update')]);

  final MethodChannel _channel;

  /// Whether the APK at [path] is a build of this app signed with the key this app is signed with.
  Future<bool> verifyApk(String path) => _ask('verifyApk', path);

  /// Hands the APK at [path] to the installer that is part of the system, addressed by name:
  /// an app the user installed that also opens APK files (a file-sharing or file-manager app)
  /// never receives it. False when no installer could be started.
  Future<bool> openInstaller(String path) => _ask('openInstaller', path);

  Future<bool> _ask(String method, String path) async =>
      await _channel.invokeMethod<bool>(method, {'path': path}) ?? false;
}
