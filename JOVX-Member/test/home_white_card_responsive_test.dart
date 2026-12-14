import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/presentation/daily_reward_home_card.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_v3_widgets.dart';

void main() {
  testWidgets('green home card fits a narrow phone and routes its actions', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var openedSavings = false;
    var openedPoints = false;
    var openedMembership = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HomeV3ValueHero(
          totalSavings: 1500000,
          monthSavings: 200000,
          pointsBalance: 455,
          daysRemaining: 118,
          hasActivity: true,
          loading: false,
          unavailable: false,
          stale: false,
          onSavingsTap: () => openedSavings = true,
          onPointsTap: () => openedPoints = true,
          onMembershipTap: () => openedMembership = true,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('1,500,000 ل.س'), findsOneWidget);
    await tester.tap(find.text('1,500,000 ل.س'));
    await tester.tap(find.text('النقاط'));
    await tester.tap(find.text('أيام العضوية'));
    expect(openedSavings, isTrue);
    expect(openedPoints, isTrue);
    expect(openedMembership, isTrue);
  });

  testWidgets('unavailable savings never shows a fabricated zero', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: HomeV3ValueHero(
          totalSavings: 0,
          monthSavings: 0,
          pointsBalance: 0,
          daysRemaining: 0,
          hasActivity: false,
          loading: false,
          unavailable: true,
          stale: false,
        ),
      ),
    ));
    expect(find.text('تعذر تحديث التوفير'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('0 ل.س'), findsNothing);
  });
  testWidgets('the daily reward card stays visible as an announcement', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: DailyRewardHomeCard(),
    )));
    expect(find.text('امسح واربح'), findsOneWidget);
    expect(find.text('شي حلو عم يتحضّر…'), findsOneWidget);
    expect(find.text('جرّب حظك'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

