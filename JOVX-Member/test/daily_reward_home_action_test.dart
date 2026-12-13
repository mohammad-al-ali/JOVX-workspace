import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/data/daily_rewards_repository.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/domain/daily_reward_models.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/presentation/daily_reward_home_card.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/presentation/daily_scratch_screen.dart';

const claim = DailyRewardClaim(id: 'reserved-today', status: 'reserved',
  reward: DailyReward(name: 'هدية', type: 'points', points: 10,
    rarity: 'common', imageUrl: '', description: ''));

DailyRewardStatus status({bool available = true, bool enabled = true,
    bool played = false, DailyRewardClaim? existing}) => DailyRewardStatus(
  eligible: true, programEnabled: enabled, available: available,
  alreadyPlayed: played, reason: '', claim: existing,
);

class TestController extends JovxController {
  @override
  bool get loggedIn => true;
  @override
  Future<void> refreshMember() async {}
  @override
  Future<void> refreshPointsBalance() async {}
}

class TestRewards extends DailyRewardsRepository {
  DailyRewardStatus next;
  bool fail = false;
  int statusCalls = 0;
  int reserves = 0;
  int reveals = 0;
  TestRewards(this.next);
  @override
  Future<DailyRewardStatus> status() async {
    statusCalls++;
    if (fail) throw Exception('offline');
    return next;
  }
  @override
  Future<DailyRewardClaim> reserve() async {
    reserves++;
    return claim;
  }
  @override
  Future<DailyRewardClaim> reveal(String claimId) async {
    reveals++;
    return DailyRewardClaim(id: claimId, status: 'revealed', reward: claim.reward);
  }
}

void main() {
  Future<void> mount(WidgetTester tester, TestRewards repository,
      {DailyRewardStatus? cached}) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TestController()..dailyRewardStatus = cached ?? status();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body:
      DailyRewardHomeCard(controller: controller, repository: repository, released: true))));
  }

  testWidgets('bootstrap status avoids duplicate startup status request', (tester) async {
    final controller = TestController();
    final repo = TestRewards(status());
    addTearDown(controller.dispose);
    Widget host() => MaterialApp(home: Scaffold(body:
      DailyRewardHomeCard(controller: controller, repository: repo, released: true)));
    await tester.pumpWidget(host());
    expect(repo.statusCalls, 0);

    controller.dailyRewardStatus = status();
    await tester.pumpWidget(host());
    await tester.pump(const Duration(seconds: 4));
    expect(repo.statusCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing bootstrap status falls back after startup grace period', (tester) async {
    final controller = TestController();
    final repo = TestRewards(status());
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body:
      DailyRewardHomeCard(controller: controller, repository: repo, released: true))));
    await tester.pump(const Duration(seconds: 2));
    expect(repo.statusCalls, 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(repo.statusCalls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving Home cancels deferred status request', (tester) async {
    final controller = TestController();
    final repo = TestRewards(status());
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body:
      DailyRewardHomeCard(controller: controller, repository: repo, released: true))));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    expect(repo.statusCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap rechecks stale unavailable status and opens reward', (tester) async {
    final repo = TestRewards(status());
    await mount(tester, repo, cached: status(available: false, enabled: false));
    await tester.tap(find.byKey(const ValueKey('daily-reward-action')));
    await tester.pumpAndSettle();
    expect(find.byType(DailyScratchScreen), findsOneWidget);
    expect(repo.reserves, 1);
  });

  testWidgets('reserved reward resumes even when no new attempt is available', (tester) async {
    final repo = TestRewards(status(available: false, played: true, existing: claim));
    await mount(tester, repo, cached: repo.next);
    await tester.tap(find.byKey(const ValueKey('daily-reward-action')));
    await tester.pumpAndSettle();
    expect(find.byType(DailyScratchScreen), findsOneWidget);
    expect(repo.reserves, 0);
  });

  testWidgets('retry opens reward with one tap after network failure', (tester) async {
    final repo = TestRewards(status())..fail = true;
    await mount(tester, repo);
    await tester.tap(find.byKey(const ValueKey('daily-reward-action')));
    await tester.pumpAndSettle();
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    repo.fail = false;
    // The error message at the top of the screen leaves first: the card is
    // as short as an ad now, so here it would sit over the button.
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyScratchScreen), findsOneWidget);
    expect(repo.reserves, 1);
  });

  testWidgets('used daily reward gives a reason without issuing another claim', (tester) async {
    final repo = TestRewards(status(available: false, played: true));
    await mount(tester, repo);
    await tester.tap(find.byKey(const ValueKey('daily-reward-action')));
    await tester.pumpAndSettle();
    expect(find.text('استخدمت مكافأتك اليوم. عد غداً لمحاولة جديدة.'), findsOneWidget);
    expect(find.byType(DailyScratchScreen), findsNothing);
    expect(repo.reserves, 0);
  });
  testWidgets('scratch confirms a single reward after sufficient erasure', (tester) async {
    final repo = TestRewards(status());
    await mount(tester, repo);
    await tester.tap(find.byKey(const ValueKey('daily-reward-action')));
    await tester.pumpAndSettle();
    final surface = find.byKey(const ValueKey('daily-scratch-surface'));
    final rect = tester.getRect(surface);
    final gesture = await tester.startGesture(rect.topLeft + const Offset(4, 4));
    for (var row = 1; row < 18 && repo.reveals == 0; row += 3) {
      for (var col = 1; col < 14 && repo.reveals == 0; col += 3) {
        await gesture.moveTo(rect.topLeft + Offset(
          rect.width * (col + .5) / 14, rect.height * (row + .5) / 18));
        await tester.pump();
      }
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(repo.reveals, 1);
    expect(find.text('تمت إضافتها إلى رصيد نقاطك'), findsOneWidget);
    expect(find.text('+10 نقطة'), findsOneWidget);
    expect(find.byKey(const ValueKey('daily-scratch-surface')), findsNothing);
    expect(tester.takeException(), isNull);
  });


  testWidgets('unreleased card asks the backend nothing and says coming soon', (tester) async {
    final controller = TestController();
    final repo = TestRewards(status());
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body:
      DailyRewardHomeCard(controller: controller, repository: repo, released: false))));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('امسح واربح'), findsOneWidget);
    expect(find.text('شي حلو عم يتحضّر…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byKey(const ValueKey('daily-reward-action')));
    await tester.pump();
    expect(find.text(DailyRewardHomeCard.comingSoonMessage), findsOneWidget);
    expect(repo.statusCalls, 0);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 10));
  });
}
