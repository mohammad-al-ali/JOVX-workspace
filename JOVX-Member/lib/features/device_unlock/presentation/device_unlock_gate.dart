import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/localization/jovx_device_unlock_strings.dart';
import '../domain/device_unlock.dart';
import 'device_unlock_controller.dart';

/// Keeps a restored session behind the phone's own security.
///
/// A session that is there when [ready] turns true was restored from storage,
/// so the app is closed until the owner proves it. A session that appears
/// while the app is ready came from a sign-in with the PIN, which is proof
/// already.
class DeviceUnlockGate extends StatefulWidget {
  const DeviceUnlockGate({
    super.key,
    required this.ready,
    required this.signedIn,
    required this.device,
    required this.onUsePin,
    required this.child,
  });

  /// False while the app is still restoring its session.
  final bool ready;
  final bool signedIn;
  final DeviceUnlock device;

  /// Signs out, so the member signs in with the PIN instead.
  final Future<void> Function() onUsePin;
  final Widget child;

  @override
  State<DeviceUnlockGate> createState() => _DeviceUnlockGateState();
}

class _DeviceUnlockGateState extends State<DeviceUnlockGate> {
  late final DeviceUnlockController controller = DeviceUnlockController(widget.device);
  bool _wasReady = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(DeviceUnlockGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final ready = widget.ready, signedIn = widget.signedIn;
    if (ready) {
      if (signedIn && !_wasReady) {
        controller.ask(JovxDeviceUnlockStrings.reason);
      } else if (!signedIn && controller.state != DeviceUnlockState.open) {
        // Signed out, here or by the server: nothing left to keep closed.
        controller.release();
      }
    }
    _wasReady = ready;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller.state == DeviceUnlockState.open) return widget.child;
          final asking = controller.state == DeviceUnlockState.asking;
          return Directionality(
            textDirection: jovxTextDirection,
            child: Scaffold(
              key: const Key('device-unlock'),
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_outline, size: 64),
                        const SizedBox(height: 16),
                        Text(
                          JovxDeviceUnlockStrings.title,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(JovxDeviceUnlockStrings.note, textAlign: TextAlign.center),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          key: const Key('device-unlock-retry'),
                          onPressed: asking ? null : () => controller.ask(JovxDeviceUnlockStrings.reason),
                          icon: const Icon(Icons.fingerprint),
                          label: Text(JovxDeviceUnlockStrings.retry),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          key: const Key('device-unlock-use-pin'),
                          onPressed: asking ? null : widget.onUsePin,
                          child: Text(JovxDeviceUnlockStrings.usePin),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
