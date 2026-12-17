import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/presentation/daily_reward_home_card.dart';

void main() {
  // "Scratch and win" is an announcement only (owner, 2026-12-14): the pages
  // behind it were removed until they are rebuilt on Spring.
  testWidgets('the card announces that it is coming and a tap says so', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: DailyRewardHomeCard()),
    ));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('امسح واربح'), findsOneWidget);
    expect(find.text('شي حلو عم يتحضّر…'), findsOneWidget);
    expect(find.text('امسح'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byKey(const ValueKey('daily-reward-action')));
    await tester.pump();
    expect(find.text(DailyRewardHomeCard.comingSoonMessage), findsOneWidget);
    // A tap opens nothing: the card is still the only page.
    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a visitor tap calls the gate and shows no notice', (tester) async {
    var gate = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: DailyRewardHomeCard(onVisitorTap: () => gate++)),
    ));
    await tester.tap(find.byKey(const ValueKey('daily-reward-action')));
    await tester.pump();
    expect(gate, 1);
    expect(find.text(DailyRewardHomeCard.comingSoonMessage), findsNothing);
  });

  testWidgets('the card keeps the sponsored ad frame: full width, 16:7', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: DailyRewardHomeCard()),
    ));
    final size = tester.getSize(find.byKey(const ValueKey('daily-reward-action')));
    expect(size.width, 400);
    expect(size.height, closeTo(400 * 7 / 16, 0.5));
  });
}
