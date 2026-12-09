import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/device_unlock/domain/device_unlock.dart';
import 'package:jovx_flutter_clean/features/device_unlock/presentation/device_unlock_controller.dart';
import 'package:jovx_flutter_clean/features/device_unlock/presentation/device_unlock_gate.dart';

class _Device implements DeviceUnlock {
  final answers = <DeviceUnlockResult>[];
  Completer<DeviceUnlockResult>? pending;
  int asked = 0;

  @override
  Future<DeviceUnlockResult> unlock(String reason) {
    asked++;
    if (answers.isNotEmpty) return Future.value(answers.removeAt(0));
    return (pending = Completer<DeviceUnlockResult>()).future;
  }
}

Widget _app(_Device device, {required bool ready, required bool signedIn, Future<void> Function()? onUsePin}) =>
    MaterialApp(
      home: DeviceUnlockGate(
        ready: ready,
        signedIn: signedIn,
        device: device,
        onUsePin: onUsePin ?? () async {},
        child: const Text('home', key: Key('home')),
      ),
    );

void main() {
  group('controller', () {
    test('a passed check opens, a refused one stays closed until it passes', () async {
      final device = _Device()..answers.addAll([DeviceUnlockResult.refused, DeviceUnlockResult.passed]);
      final controller = DeviceUnlockController(device);
      expect(controller.state, DeviceUnlockState.open);
      await controller.ask('reason');
      expect(controller.state, DeviceUnlockState.closed);
      await controller.ask('reason');
      expect(controller.state, DeviceUnlockState.open);
    });

    test('a phone without a screen lock opens as before', () async {
      final controller = DeviceUnlockController(_Device()..answers.add(DeviceUnlockResult.unavailable));
      await controller.ask('reason');
      expect(controller.state, DeviceUnlockState.open);
    });

    test('a release during the prompt wins over a late refusal', () async {
      final device = _Device();
      final controller = DeviceUnlockController(device);
      final asking = controller.ask('reason');
      expect(controller.state, DeviceUnlockState.asking);
      controller.release();
      device.pending!.complete(DeviceUnlockResult.refused);
      await asking;
      expect(controller.state, DeviceUnlockState.open);
    });

    test('one prompt at a time', () async {
      final device = _Device();
      final controller = DeviceUnlockController(device);
      final first = controller.ask('reason');
      await controller.ask('reason');
      expect(device.asked, 1);
      device.pending!.complete(DeviceUnlockResult.passed);
      await first;
    });
  });

  group('gate', () {
    testWidgets('a session restored at start is closed until the phone confirms its owner', (tester) async {
      final device = _Device();
      await tester.pumpWidget(_app(device, ready: false, signedIn: false));
      expect(find.byKey(const Key('home')), findsOneWidget, reason: 'the splash shows while restoring');
      expect(device.asked, 0);

      await tester.pumpWidget(_app(device, ready: true, signedIn: true));
      await tester.pump();
      expect(device.asked, 1);
      expect(find.byKey(const Key('device-unlock')), findsOneWidget);
      expect(find.byKey(const Key('home')), findsNothing);

      device.pending!.complete(DeviceUnlockResult.refused);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home')), findsNothing);

      device.answers.add(DeviceUnlockResult.passed);
      await tester.tap(find.byKey(const Key('device-unlock-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home')), findsOneWidget);
    });

    testWidgets('a sign-in with the PIN in this run is never asked again', (tester) async {
      final device = _Device();
      await tester.pumpWidget(_app(device, ready: true, signedIn: false));
      await tester.pumpWidget(_app(device, ready: true, signedIn: true));
      await tester.pumpAndSettle();
      expect(device.asked, 0);
      expect(find.byKey(const Key('home')), findsOneWidget);
    });

    testWidgets('a session restored on a later attempt is closed too', (tester) async {
      final device = _Device()..answers.add(DeviceUnlockResult.refused);
      // The first restore failed (no network): ready and signed out.
      await tester.pumpWidget(_app(device, ready: false, signedIn: false));
      await tester.pumpWidget(_app(device, ready: true, signedIn: false));
      expect(device.asked, 0);
      // The retry restores the stored session.
      await tester.pumpWidget(_app(device, ready: false, signedIn: false));
      await tester.pumpWidget(_app(device, ready: true, signedIn: true));
      await tester.pumpAndSettle();
      expect(device.asked, 1);
      expect(find.byKey(const Key('home')), findsNothing);
    });

    testWidgets('choosing the PIN signs out, which opens the way to sign-in', (tester) async {
      final device = _Device()..answers.add(DeviceUnlockResult.refused);
      var signedOut = 0;
      await tester.pumpWidget(_app(device, ready: true, signedIn: true, onUsePin: () async => signedOut++));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('device-unlock-use-pin')));
      await tester.pump();
      expect(signedOut, 1);
      await tester.pumpWidget(_app(device, ready: true, signedIn: false));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home')), findsOneWidget);
    });
  });
}
