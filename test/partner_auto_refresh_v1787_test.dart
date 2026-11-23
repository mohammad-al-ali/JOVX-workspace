import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/features/partner_mode/services/partner_auto_refresh.dart';
import '../lib/features/partner_mode/services/partner_push_signal.dart';

void main() {
  testWidgets('refreshes on push and timer, skips hidden and background screens', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var calls = 0;
    var active = true;
    final refresh = PartnerAutoRefresh(refresh: () async { calls++; }, active: () => active);
    PartnerPushSignal.bump();
    await tester.pump();
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 2);
    active = false;
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 2);
    active = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    PartnerPushSignal.bump();
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 3);
    refresh.dispose();
    PartnerPushSignal.bump();
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 3);
  });
  testWidgets('does not overlap refresh requests', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final pending = Completer<void>();
    var calls = 0;
    final refresh = PartnerAutoRefresh(refresh: () { calls++; return pending.future; }, active: () => true);
    PartnerPushSignal.bump();
    PartnerPushSignal.bump();
    await tester.pump(const Duration(seconds: 60));
    expect(calls, 1);
    pending.complete();
    await tester.pump();
    refresh.dispose();
  });
}
