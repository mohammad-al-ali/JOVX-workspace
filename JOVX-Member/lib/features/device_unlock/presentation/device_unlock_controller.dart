import 'package:flutter/foundation.dart';

import '../domain/device_unlock.dart';

enum DeviceUnlockState { open, asking, closed }

/// Whether the signed-in app is open on this start.
///
/// A session restored when the app starts is closed until the phone's owner
/// proves it with the phone's own security. A sign-in with the PIN in this run
/// is already proof, so it never closes.
class DeviceUnlockController extends ChangeNotifier {
  DeviceUnlockController(this.device);

  final DeviceUnlock device;
  DeviceUnlockState state = DeviceUnlockState.open;
  bool _disposed = false;
  int _run = 0;

  /// Closes the app and asks. A phone without a screen lock cannot be asked,
  /// so the app opens as it did before.
  Future<void> ask(String reason) async {
    if (state == DeviceUnlockState.asking) return;
    final run = ++_run;
    _set(DeviceUnlockState.asking);
    final DeviceUnlockResult result;
    try {
      result = await device.unlock(reason);
    } catch (_) {
      if (run == _run) _set(DeviceUnlockState.closed);
      return;
    }
    // Released meanwhile (the member chose the PIN): that answer stands.
    if (run != _run) return;
    _set(result == DeviceUnlockResult.refused ? DeviceUnlockState.closed : DeviceUnlockState.open);
  }

  /// Opens without asking: the session is gone, or the PIN path was taken.
  void release() {
    _run++;
    _set(DeviceUnlockState.open);
  }

  void _set(DeviceUnlockState next) {
    if (_disposed || state == next) return;
    state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
