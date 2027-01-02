import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/app_cache.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/domain/daily_reward_models.dart';
import 'package:jovx_flutter_clean/features/home/data/home_bootstrap_repository.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_screen.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

class FakeSessions extends SessionStore {
  StoredSession? stored;
  int generation = 0;
  String? identity;

  @override
  StoredSession? get currentMember => stored;
  @override
  int get memberGeneration => generation;
  @override
  String? get memberIdentity => identity;
  @override
  Future<StoredSession?> readMember() async => stored;
  @override
  Future<void> writeMember(StoredSession session, {int? expectedGeneration}) async {
    if (expectedGeneration != null && expectedGeneration != generation) return;
    stored = session;
    identity = session.accessToken;
  }
  @override
  Future<StoredSession?> readPartner() async => null;
  @override
  Future<void> clearPartner() async {}
  @override
  Future<void> clearMember() async {
    stored = null;
    identity = null;
    generation++;
  }
}

class FakeCache extends AppCache {
  final saved = <MemberSnapshot>[];
  @override
  Future<void> saveMember(MemberSnapshot member) async => saved.add(member);
  @override
  Future<void> clearMember() async {}
}

class FakeBootstrap extends HomeBootstrapRepository {
  Future<HomeBootstrapSnapshot> Function() handler;
  int calls = 0;
  FakeBootstrap(this.handler);
  @override
  Future<HomeBootstrapSnapshot> load() {
    calls++;
    return handler();
  }
}

class FakeMemberRepo extends MemberRepository {
  Future<MemberSnapshot> Function() handler;
  int calls = 0;
  FakeMemberRepo(this.handler);
  @override
  Future<MemberSnapshot> me() {
    calls++;
    return handler();
  }
}

class TestController extends JovxController {
  TestController({
    required super.sessions,
    required super.cache,
    required super.memberRepo,
    required super.homeBootstrapRepo,
  });
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;

  @override
  Future<void> refreshPointsBalance() async {}
}

MemberSnapshot member(String number) => MemberSnapshot(
  name: 'Test Member', phone: '', memberNumber: number,
  status: 'active', planNameAr: 'Test', expiresAt: null,
  familySlots: 0, daysRemaining: 0, savings: 0, points: 0,
  avatarUrl: '', membershipKind: 'primary', primaryMembershipId: number,
  recentTransactions: const [],
);

HomeBootstrapSnapshot bootstrap(String number) => HomeBootstrapSnapshot(
  member: member(number),
  dailyReward: DailyRewardStatus.fromJson(const {}),
);

StoredSession session(String id) => StoredSession(
  // A Spring session: the only kind the controller accepts.
  accessToken: id, refreshToken: 'r1.${id.padRight(43, 'x')}',
);

void main() {
  late FakeSessions sessions;
  late FakeCache cache;
  late FakeBootstrap home;
  late FakeMemberRepo repo;
  late TestController controller;

  setUp(() {
    sessions = FakeSessions();
    cache = FakeCache();
    home = FakeBootstrap(() async => throw JovxApiException('NETWORK_ERROR'));
    repo = FakeMemberRepo(() async => throw JovxApiException('NETWORK_ERROR'));
    controller = TestController(
      sessions: sessions, cache: cache, memberRepo: repo,
      homeBootstrapRepo: home,
    );
  });

  test('failed endpoints expose a recoverable state and preserve session', () async {
    await controller.acceptMemberSession(session('A'));
    await controller.refreshMember();
    expect(controller.member, isNull);
    expect(controller.memberRefreshing, isFalse);
    expect(controller.memberLoadErrorCode, 'NETWORK_ERROR');
    expect(controller.memberLoadError, isNotEmpty);
    expect(controller.loggedIn, isTrue);
    expect(sessions.stored?.accessToken, 'A');
    expect(home.calls, 1);
    expect(repo.calls, 1);
  });

  test('retry clears the error and recovers through member-me fallback', () async {
    await controller.acceptMemberSession(session('A'));
    await controller.refreshMember();
    repo.handler = () async => member('A');
    await controller.refreshMember();
    expect(controller.member?.memberNumber, 'A');
    expect(controller.memberLoadError, isEmpty);
    expect(controller.memberLoadErrorCode, isEmpty);
    expect(controller.memberRefreshing, isFalse);
    expect(repo.calls, 2);
  });

  test('concurrent refresh requests share one in-flight operation', () async {
    final pending = Completer<HomeBootstrapSnapshot>();
    home.handler = () => pending.future;
    await controller.acceptMemberSession(session('A'));
    final first = controller.refreshMember();
    final second = controller.refreshMember();
    expect(home.calls, 1);
    pending.complete(bootstrap('A'));
    await Future.wait([first, second]);
    expect(controller.member?.memberNumber, 'A');
  });

  test('an old account response cannot replace a newer session', () async {
    final old = Completer<HomeBootstrapSnapshot>();
    home.handler = () => old.future;
    await controller.acceptMemberSession(session('A'));
    home.handler = () async => bootstrap('B');
    await controller.acceptMemberSession(session('B'));
    await controller.refreshMember();
    old.complete(bootstrap('A'));
    await Future<void>.delayed(Duration.zero);
    expect(controller.member?.memberNumber, 'B');
    expect(cache.saved.map((m) => m.memberNumber), isNot(contains('A')));
    expect(controller.memberLoadError, isEmpty);
  });

  test('logout invalidates an outstanding account response', () async {
    final pending = Completer<HomeBootstrapSnapshot>();
    home.handler = () => pending.future;
    await controller.acceptMemberSession(session('A'));
    await controller.logout();
    pending.complete(bootstrap('A'));
    await Future<void>.delayed(Duration.zero);
    expect(controller.loggedIn, isFalse);
    expect(controller.member, isNull);
    expect(controller.memberLoadError, isEmpty);
  });

  testWidgets('an unresolved load ends in a bounded timeout', (tester) async {
    home.handler = () => Completer<HomeBootstrapSnapshot>().future;
    repo.handler = () => Completer<MemberSnapshot>().future;
    await controller.acceptMemberSession(session('A'));
    await tester.pump(const Duration(seconds: 61));
    expect(controller.memberRefreshing, isFalse);
    expect(controller.memberLoadErrorCode, 'MEMBER_LOAD_TIMEOUT');
    expect(controller.loggedIn, isTrue);
  });

  testWidgets('profile offers a retry and recovers without re-login', (tester) async {
    await controller.acceptMemberSession(session('A'));
    await controller.refreshMember();
    await tester.pumpWidget(MaterialApp(
      home: ProfileScreen(controller: controller),
    ));
    await tester.pump();
    expect(find.text('تعذر تحميل الحساب'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    repo.handler = () async => member('A');
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('تعذر تحميل الحساب'), findsNothing);
    expect(controller.member?.memberNumber, 'A');
    expect(controller.loggedIn, isTrue);
  });

  testWidgets('guest profile retains its existing login entry', (tester) async {
    controller.continueAsGuest();
    await tester.pumpWidget(MaterialApp(
      home: ProfileScreen(controller: controller),
    ));
    await tester.pump();
    expect(find.text('سجّل الدخول'), findsOneWidget);
    expect(find.text('تعذر تحميل الحساب'), findsNothing);
  });
}

