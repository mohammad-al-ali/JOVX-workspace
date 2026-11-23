import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/utils/admin_numbers.dart';
import 'package:jovx_admin_flutter/features/rewards/rewards_hub_screen.dart';
import 'package:jovx_admin_flutter/features/rewards/rewards_admin_screen.dart';
import 'package:jovx_admin_flutter/features/points/points_control_screen.dart';
import 'package:jovx_admin_flutter/features/ads/ads_admin_screen.dart';
import 'package:jovx_admin_flutter/features/more/more_screen.dart';
import 'admin_commerce_phase3_test.dart';

class RewardsWorkspaceFixture extends CommerceWorkspaceFixture {
  bool failAds = false,
      failPoints = false,
      failDraws = false,
      failCreate = false;
  String pointsRole = 'admin';
  int dailyPoints = 5, createdDraws = 0, configSaves = 0, rolloutSaves = 0;
  List<Map<String, dynamic>>? sentPrizes;
  Completer<Map<String, dynamic>>? delayedPoints, delayedDraw;
  final statusChanges = <String>[];
  final config = <String, dynamic>{
    'enabled': true,
    'daily_login_enabled': true,
    'partner_purchase_enabled': false,
    'store_purchase_enabled': false,
    'redemption_enabled': false,
  };
  @override
  Future<Map<String, dynamic>> adsOverview() async {
    calls.add('ads');
    if (failAds) throw const AdminApiException('NETWORK_TIMEOUT');
    return {
      'runtime_enabled': true,
      'runtime_mode': 'live',
      'can_manage_runtime': false,
      'can_mark_paid': false,
      'partners': [],
      'placements': [
        {'code': 'home_spotlight', 'is_enabled': true},
        {'code': 'rewarded_watch', 'is_enabled': true},
      ],
      'campaigns': [
        {
          'id': 'video-1',
          'name': 'فيديو تعريف المتجر',
          'status': 'active',
          'campaign_type': 'rewarded_video',
          'created_at': '2026-10-05T10:00:00Z',
          'reward_points': 5,
          'reward_target_completions': 1000,
          'rewarded_completed': 120,
          'rewarded_points_issued': 600,
          'advertiser': {'display_name': 'JOVX'},
          'creatives': [
            {'placement_code': 'rewarded_watch'},
          ],
        },
        {
          'id': 'video-2',
          'name': 'فيديو بانتظار الدفع',
          'status': 'draft',
          'campaign_type': 'rewarded_video',
          'created_at': '2026-10-05T10:00:00Z',
          'agreed_price': 10000,
          'billing': [
            {'payment_status': 'unpaid'},
          ],
          'reward_points': 10,
          'advertiser': {'display_name': 'المعلن'},
        },
        {
          'id': 'ad',
          'name': 'إعلان صورة',
          'status': 'active',
          'campaign_type': 'display',
          'created_at': '2026-10-05T10:00:00Z',
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> pointsOverview() async {
    calls.add('points');
    if (failPoints) throw const AdminApiException('NETWORK_TIMEOUT');
    return delayedPoints?.future ??
        {
          'role': pointsRole,
          'config': {...config, 'daily_login_points': dailyPoints},
          'gates': {
            'can_enable_store_purchase': false,
            'can_enable_redemption': false,
          },
          'stats': {
            'outstanding_points': 450,
            'issued_points': 500,
            'redeemed_points': 50,
            'active_members': 12,
          },
          'sources': [],
          'funding': {},
        };
  }

  @override
  Future<void> savePointsConfig({
    required int dailyLoginPoints,
    required bool enabled,
    required bool dailyLoginEnabled,
  }) async {
    configSaves++;
    dailyPoints = dailyLoginPoints;
    config['enabled'] = enabled;
    config['daily_login_enabled'] = dailyLoginEnabled;
  }

  @override
  Future<void> setPointsRollout({
    required bool partnerPurchaseEnabled,
    required bool storePurchaseEnabled,
    required bool redemptionEnabled,
  }) async {
    rolloutSaves++;
    config['partner_purchase_enabled'] = partnerPurchaseEnabled;
    config['store_purchase_enabled'] = storePurchaseEnabled;
    config['redemption_enabled'] = redemptionEnabled;
  }

  @override
  Future<Map<String, dynamic>> dailyRewardsOverview() async {
    calls.add('daily');
    return {
      'program': {'enabled': true},
      'health': {'default_campaign_ready': true, 'fallback_ready': true},
      'today': {},
      'activity': [],
      'campaigns': [
        {
          'id': 'daily',
          'name': 'الجوائز اليومية',
          'campaign_kind': 'default',
          'active': true,
          'items': [
            {
              'id': 'fallback',
              'campaign_id': 'daily',
              'name': 'نقاط احتياطية',
              'reward_type': 'points',
              'points_value': 5,
              'active': true,
              'unlimited': true,
              'is_fallback': true,
              'weight': 10,
            },
            {
              'id': 'gift',
              'campaign_id': 'daily',
              'name': 'قسيمة تجريبية',
              'reward_type': 'coupon',
              'active': true,
              'quantity': 20,
              'allocated_count': 0,
              'weight': 2,
            },
          ],
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> rewardsOverview() async {
    calls.add('draws');
    if (failDraws) throw const AdminApiException('NETWORK_TIMEOUT');
    return {
      'cycles': [
        {
          'id': 'cycle',
          'title': 'سحب أكتوبر',
          'code': 'OCT',
          'status': 'open',
          'created_at': '2026-10-05T10:00:00Z',
        },
      ],
      'prizes': [
        {
          'id': 'prize',
          'cycle_id': 'cycle',
          'name': 'جائزة تجريبية',
          'quantity': 3,
        },
      ],
      'winners': [],
      'fairness': {},
    };
  }

  @override
  Future<Map<String, dynamic>> createRewardDrawPackage({
    required String title,
    required String code,
    required List<Map<String, dynamic>> prizes,
  }) async {
    createdDraws++;
    sentPrizes = prizes;
    if (failCreate) throw const AdminApiException('DRAW_PACKAGE_FAILED');
    return delayedDraw?.future ??
        {
          'package': {'cycle_id': 'new'},
        };
  }

  @override
  Future<Map<String, dynamic>> setAdCampaignStatus(
    String campaignId,
    String status,
  ) async {
    statusChanges.add('$campaignId:$status');
    return {};
  }

  @override
  Future<Map<String, dynamic>> transactions() async {
    calls.add('transactions');
    return {};
  }

  @override
  Future<Map<String, dynamic>> audit() async {
    calls.add('audit');
    return {};
  }

  @override
  Future<Map<String, dynamic>> accountDeletions({
    String status = 'pending',
  }) async {
    calls.add('deletions');
    return {};
  }
}

Finder field(String label) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.labelText == label,
);
Future<void> section(WidgetTester tester, String title) async {
  final chip = find.widgetWithText(ChoiceChip, title);
  await tester.ensureVisible(chip);
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {});
  test(
    'whole quantities accept Arabic digits without silently repairing invalid counts',
    () {
      expect(parseAdminWholeNumber('١٢'), 12);
      expect(parseAdminWholeNumber('۱۲'), 12);
      expect(parseAdminWholeNumber('0'), 0);
      for (final value in ['-1', '1.5', 'bad', '']) {
        expect(parseAdminWholeNumber(value), isNull);
      }
    },
  );
  test(
    'program routes have the rewards root while records retain their own root',
    () {
      for (final id in [
        AdminDestinationId.points,
        AdminDestinationId.dailyRewards,
        AdminDestinationId.rewards,
        AdminDestinationId.ads,
        AdminDestinationId.notifications,
      ]) {
        expect(AdminDestinationRegistry.rootOf(id), AdminRootSection.rewards);
      }
      expect(
        AdminDestinationRegistry.rootOf(AdminDestinationId.audit),
        AdminRootSection.more,
      );
    },
  );
  testWidgets(
    'rewards hub loads only visited sections and preserves point edits through navigation and sync',
    (tester) async {
      final repo = RewardsWorkspaceFixture();
      final key = GlobalKey<RewardsHubScreenState>();
      await showWorkspace(
        tester,
        RewardsHubScreen(
          key: key,
          repository: repo,
          capabilities: AdminCapabilities.forRole('admin'),
          onOpenDestination: (_) async {},
        ),
      );
      expect(repo.calls, ['ads']);
      expect(find.text('إعلان صورة'), findsNothing);
      await section(tester, 'النقاط');
      expect(repo.calls, ['ads', 'points']);
      key.currentState!.pointsKey.currentState!.enabled = false;
      await section(tester, 'امسح واربح');
      expect(repo.calls.last, 'daily');
      await section(tester, 'النقاط');
      expect(repo.calls.where((c) => c == 'points').length, 1);
      expect(
        key.currentState!.pointsKey.currentState!.enabled,
        false,
      );
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(
        key.currentState!.pointsKey.currentState!.enabled,
        false,
      );
      expect(repo.configSaves, 0);
      await section(tester, 'السحوبات');
      expect(repo.calls.last, 'draws');
      expect(find.text('إنشاء سحب'), findsOneWidget);
      expect(field('اسم السحب'), findsNothing);
    },
  );
  testWidgets(
    'record hub does not preload rewards and support cannot fetch programs',
    (tester) async {
      final repo = RewardsWorkspaceFixture();
      await showWorkspace(
        tester,
        RewardsHubScreen(
          repository: repo,
          capabilities: AdminCapabilities.forRole('support'),
          onOpenDestination: (_) async {},
        ),
      );
      expect(repo.calls, isEmpty);
      await showWorkspace(
        tester,
        MoreScreen(
          repository: repo,
          capabilities: AdminCapabilities.forRole('admin'),
          programsEnabled: false,
          onOpenDestination: (_) async {},
          onLogout: () {},
        ),
      );
      expect(repo.calls, containsAll(['transactions', 'audit', 'deletions']));
      expect(repo.calls.length, 3);
    },
  );
  testWidgets(
    'points error retry, invalid values and save keep general and rollout APIs separate',
    (tester) async {
      final repo = RewardsWorkspaceFixture()..failPoints = true;
      final key = GlobalKey<PointsControlScreenState>();
      await showWorkspace(
        tester,
        PointsControlScreen(key: key, repository: repo),
      );
      expect(find.textContaining('نقطة في أرصدة'), findsNothing);
      repo.failPoints = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(field('نقاط الدخول اليومية'), findsNothing);
      await key.currentState!.save();
      await tester.pumpAndSettle();
      expect(repo.dailyPoints, 0);
      expect(repo.configSaves, 1);
      expect(repo.rolloutSaves, 0);
      await key.currentState!.saveRollout();
      expect(repo.rolloutSaves, 0);
    },
  );
  testWidgets('super admin rollout still requires explicit confirmation', (
    tester,
  ) async {
    final repo = RewardsWorkspaceFixture()..pointsRole = 'super_admin';
    final key = GlobalKey<PointsControlScreenState>();
    await showWorkspace(
      tester,
      PointsControlScreen(key: key, repository: repo),
    );
    final first = key.currentState!.saveRollout();
    await tester.pumpAndSettle();
    expect(repo.rolloutSaves, 0);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    await first;
    expect(repo.rolloutSaves, 0);
    final second = key.currentState!.saveRollout();
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد التغييرات'));
    await tester.pumpAndSettle();
    await second;
    expect(repo.rolloutSaves, 1);
  });
  testWidgets(
    'reward creation validates count and keeps draft on failure while preventing duplicate submission',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = RewardsWorkspaceFixture()..failCreate = true;
      await showWorkspace(
        tester,
        RewardsAdminScreen(repository: repo, embedded: true),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'إنشاء سحب'));
      await tester.pumpAndSettle();
      await tester.enterText(field('اسم السحب'), 'سحب تجريبي');
      await tester.enterText(field('كود السحب'), 'TEST');
      await tester.enterText(field('اسم الجائزة'), 'جائزة');
      await tester.enterText(field('عدد الفائزين'), '0');
      await tester.tap(find.text('إضافة إلى قائمة الجوائز'));
      await tester.pumpAndSettle();
      expect(find.textContaining('إنشاء السحب بـ'), findsNothing);
      expect(repo.createdDraws, 0);
      await tester.enterText(field('عدد الفائزين'), '٢');
      await tester.tap(find.text('إضافة إلى قائمة الجوائز'));
      await tester.pumpAndSettle();
      var submit = find.textContaining('إنشاء السحب بـ');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repo.createdDraws, 1);
      expect(repo.sentPrizes!.single['quantity'], 2);
      expect(
        tester.widget<TextField>(field('اسم السحب')).controller!.text,
        'سحب تجريبي',
      );
      repo.failCreate = false;
      repo.delayedDraw = Completer<Map<String, dynamic>>();
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      await tester.tap(submit, warnIfMissed: false);
      await tester.pump();
      expect(repo.createdDraws, 2);
      repo.delayedDraw!.complete({
        'package': {'cycle_id': 'new'},
      });
      await tester.pumpAndSettle();
      expect(field('اسم السحب'), findsNothing);
    },
  );
  testWidgets(
    'video payment gates and campaign completion confirmation remain enforced',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = RewardsWorkspaceFixture();
      await showWorkspace(
        tester,
        AdsAdminScreen(
          repository: repo,
          role: 'partner_ops',
          embedded: true,
          rewardedOnly: true,
        ),
      );
      expect(find.text('إعلان صورة'), findsNothing);
      expect(find.text('تأكيد الدفع'), findsNothing);
      await section(tester, 'مسودة');
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'تشغيل'))
            .onPressed,
        isNull,
      );
      await section(tester, 'تعمل الآن');
      final end = find.widgetWithText(TextButton, 'إنهاء');
      await tester.ensureVisible(end);
      await tester.tap(end);
      await tester.pumpAndSettle();
      expect(repo.statusChanges, isEmpty);
      await tester.tap(find.text('رجوع'));
      await tester.pumpAndSettle();
      expect(repo.statusChanges, isEmpty);
      await tester.tap(end);
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد الإنهاء'));
      await tester.pumpAndSettle();
      expect(repo.statusChanges, ['video-1:completed']);
    },
  );
  testWidgets('video load failure retries without an empty-success state', (
    tester,
  ) async {
    final repo = RewardsWorkspaceFixture()..failAds = true;
    await showWorkspace(
      tester,
      AdsAdminScreen(
        repository: repo,
        role: 'admin',
        embedded: true,
        rewardedOnly: true,
      ),
    );
    expect(find.text('لا توجد فيديوهات بعد.'), findsNothing);
    repo.failAds = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('فيديو تعريف المتجر'), findsOneWidget);
  });
  testWidgets(
    'daily changes remain drafts while switching sections and refreshing',
    (tester) async {
      final repo = RewardsWorkspaceFixture();
      final key = GlobalKey<RewardsHubScreenState>();
      await showWorkspace(
        tester,
        RewardsHubScreen(
          key: key,
          repository: repo,
          capabilities: AdminCapabilities.forRole('admin'),
          onOpenDestination: (_) async {},
        ),
      );
      await section(tester, 'امسح واربح');
      await tester.scrollUntilVisible(
        find.text('قسيمة تجريبية'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      final card = find.ancestor(
        of: find.text('قسيمة تجريبية'),
        matching: find.byType(Card),
      );
      final toggle = find.descendant(of: card, matching: find.byType(Switch));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(key.currentState!.dailyKey.currentState!.hasDrafts, isTrue);
      await section(tester, 'السحوبات');
      await section(tester, 'امسح واربح');
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(key.currentState!.dailyKey.currentState!.hasDrafts, isTrue);
      expect(find.text('اعتماد التغييرات'), findsOneWidget);
    },
  );
  testWidgets('saving one points group preserves the other group draft', (
    tester,
  ) async {
    final repo = RewardsWorkspaceFixture()..pointsRole = 'super_admin';
    final key = GlobalKey<PointsControlScreenState>();
    await showWorkspace(
      tester,
      PointsControlScreen(key: key, repository: repo),
    );
    key.currentState!.partnerPurchaseEnabled = true;
    await key.currentState!.save();
    await tester.pumpAndSettle();
    expect(repo.dailyPoints, 0);
    expect(repo.rolloutSaves, 0);
    expect(key.currentState!.partnerPurchaseEnabled, isTrue);
    expect(key.currentState!.hasRolloutDraft, isTrue);
  });
  testWidgets(
    'points disposed during a request does not write to disposed controllers',
    (tester) async {
      final repo = RewardsWorkspaceFixture()
        ..delayedPoints = Completer<Map<String, dynamic>>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PointsControlScreen(repository: repo)),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      repo.delayedPoints!.complete({
        'config': {'daily_login_points': 5},
      });
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
