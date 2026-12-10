import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../domain/device_unlock.dart';

/// [DeviceUnlock] on the system prompt: biometrics first, the phone's own
/// PIN, pattern or password as the fallback the system offers.
final class LocalAuthDeviceUnlock implements DeviceUnlock {
  LocalAuthDeviceUnlock([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<DeviceUnlockResult> unlock(String reason) async {
    try {
      if (!await _auth.isDeviceSupported()) return DeviceUnlockResult.unavailable;
      final passed = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
      return passed ? DeviceUnlockResult.passed : DeviceUnlockResult.refused;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        LocalAuthExceptionCode.noCredentialsSet => DeviceUnlockResult.unavailable,
        _ => DeviceUnlockResult.refused,
      };
    } on MissingPluginException {
      // A platform without the plugin (tests, web preview) has nothing to ask.
      return DeviceUnlockResult.unavailable;
    } on PlatformException {
      return DeviceUnlockResult.refused;
    }
  }
}
