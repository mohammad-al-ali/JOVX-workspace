import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/features/daily_rewards/daily_rewards_admin_screen.dart';
import 'package:jovx_admin_flutter/features/ads/ads_admin_screen.dart';

class RewardRepo implements AdminRepository {
  final saved = <Map<String, dynamic>>[];
  bool failSecond = false;
  String videoPath = '';
  String payment = 'paid';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<Map<String, dynamic>> dailyPrizeProducts() async => {'products': []};
  @override
  Future<Map<String, dynamic>> dailyRewardsOverview() async => {
    'program': {'enabled': true}, 'health': {}, 'today': {},
    'campaigns': [{'id': 'daily', 'campaign_kind': 'default', 'items': saved}],
  };
  @override
  Future<Map<String, dynamic>> createDailyRewardItem({
    required String campaignId, required String name, required String rewardType,
    required int pointsValue, required int quantity, required double weight,
    required String rarity, bool active = true, bool unlimited = false,
    int? dailyLimit, bool isFallback = false, String imageUrl = '',
    String description = '', String? productId, int? voucherValueSyp,
    String? pickupPartnerId, String? pickupAddress, int pickupDays = 30,
  }) async {
    if (failSecond && saved.length == 1) {
      throw const AdminApiException('REWARD_INVALID', status: 400);
    }
    final row = <String, dynamic>{'id': 'saved-${saved.length}',
      'name': name, 'points_value': pointsValue, 'active': active,
      'reward_type': rewardType, 'quantity': quantity, 'weight': weight,
      'is_fallback': isFallback, 'unlimited': unlimited};
    saved.add(row);
    return {'reward': row};
  }
  @override
  Future<Map<String, dynamic>> adsOverview() async => {
    'campaigns': [{'id': 'v', 'name': 'فيديو', 'campaign_type': 'rewarded_video',
      'status': 'draft', 'agreed_price': 100, 'billing': {'payment_status': payment},
      'creatives': [{'video_path': videoPath, 'placement_code': 'rewarded_watch'}]}],
  };
}
Future<void> setup(WidgetTester t, RewardRepo repo) async {
  await t.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(MaterialApp(home: DailyRewardsAdminScreen(repository: repo)));
  await t.pumpAndSettle();
}
Future<void> saveEditor(WidgetTester t, String value) async {
  await t.enterText(find.widgetWithText(TextField, 'عدد النقاط التي يفوز بها الزبون'), value);
  await t.ensureVisible(find.text('حفظ الجائزة'));
  await t.tap(find.text('حفظ الجائزة'));
  await t.pumpAndSettle();
}
Future<void> add(WidgetTester t, String value) async {
  await t.ensureVisible(find.text('إضافة قيمة نقاط أو جائزة'));
  await t.tap(find.text('إضافة قيمة نقاط أو جائزة'));
  await t.pumpAndSettle();
  await saveEditor(t, value);
}
Future<void> publish(WidgetTester t) async {
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  await t.tap(find.text('اعتماد التغييرات'));
  await t.pumpAndSettle();
  await t.tap(find.text('اعتماد الآن'));
  await t.pumpAndSettle();
}
void main() {
  testWidgets('editing an unsaved prize sends the edited value once', (t) async {
    final repo = RewardRepo();
    await setup(t, repo);
    await add(t, '20');
    await t.ensureVisible(find.text('20 نقطة'));
    await t.tap(find.text('20 نقطة'));
    await t.pumpAndSettle();
    await saveEditor(t, '30');
    await publish(t);
    expect(repo.saved.length, 1);
    expect(repo.saved.single['points_value'], 30);
    expect(t.takeException(), isNull);
  });
  testWidgets('partial publish retries only unacknowledged prizes', (t) async {
    final repo = RewardRepo()..failSecond = true;
    await setup(t, repo);
    await add(t, '20');
    await add(t, '30');
    await publish(t);
    expect(repo.saved.length, 1);
    repo.failSecond = false;
    await publish(t);
    expect(repo.saved.map((r) => r['points_value']).toList(), [20, 30]);
    expect(t.takeException(), isNull);
  });
  for (final scenario in [('', 'paid', false), ('video.mp4', 'unpaid', false),
    ('video.mp4', 'refunded', false), ('video.mp4', 'paid', true)]) {
    testWidgets('video start gate ${scenario.$1}/${scenario.$2}', (t) async {
      final repo = RewardRepo()..videoPath = scenario.$1..payment = scenario.$2;
      await t.pumpWidget(MaterialApp(home: AdsAdminScreen(repository: repo,
        role: 'super_admin', rewardedOnly: true)));
      await t.pumpAndSettle();
      final button = t.widget<FilledButton>(find.widgetWithText(FilledButton, 'تشغيل'));
      expect(button.onPressed != null, scenario.$3);
      expect(t.takeException(), isNull);
    });
  }
}
