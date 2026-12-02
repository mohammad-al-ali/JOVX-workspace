import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/points/data/points_repository.dart';
import 'package:jovx_flutter_clean/features/points/domain/points_models.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_view_state.dart';

Map<String, dynamic> fixture({bool enabled = true, bool store = true,
    bool partner = false, bool redemption = true, bool active = true,
    bool family = false, int balance = 79, int stock = 9}) => {
  'balance': balance, 'balance_value_syp': balance * 100,
  'available_balance': active ? balance : 0, 'membership_active': active,
  'wallet_status': active ? 'active' : 'frozen',
  'membership_kind': family ? 'family' : 'primary', 'wallet_shared': family,
  'redemption_enabled': enabled && redemption && active && !family,
  'economy': {'enabled': enabled, 'store_purchase_enabled': store,
    'partner_purchase_enabled': partner, 'redemption_enabled': redemption,
    'daily_login_enabled': true, 'daily_login_points': 1},
  'rule': {'syp_per_point': 10000, 'redemption_syp_per_point': 100},
  'summary': {'earned_total': 279, 'spent_total': 200, 'entries': 12},
  'rows': [
    {'id': 'purchase', 'direction': 'credit', 'points': 51,
      'source_type': 'STORE_PURCHASE', 'gross_syp': 510000,
      'partner_name': '', 'metadata': {'seller': 'محمصة فرحان'},
      'created_at': '2026-09-14T10:43:00'},
    {'id': 'redeem', 'direction': 'debit', 'points': 200,
      'source_type': 'STORE_REWARD_REDEMPTION',
      'created_at': '2026-09-14T09:10:00'},
  ],
  'rewards': [{'product_code': 'voucher', 'name': 'قسيمة JOVX بقيمة 200 ل.س',
    'seller_name': 'JOVX', 'points_price': 200, 'stock_qty': stock,
    'fulfillment': 'digital'}],
};

class FakePointsRepository extends PointsRepository {
  PointsSnapshot value;
  Object? failure;
  Completer<PointsSnapshot>? pending;
  int reads = 0;
  int redemptions = 0;
  FakePointsRepository(Map<String, dynamic> json) : value = PointsSnapshot.fromJson(json);
  @override
  Future<PointsSnapshot> load() async {
    reads++;
    if (failure != null) throw failure!;
    if (pending != null) return pending!.future;
    return value;
  }
  @override
  Future<Map<String, dynamic>> redeemStoreProduct({required String productCode, int qty = 1}) async {
    redemptions++;
    return {'order_number': 'TEST'};
  }
}

void main() {
  setUpAll(() async {
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (await font.exists()) {
      final loader = FontLoader('JovxQaArabic')
        ..addFont(Future.value(ByteData.sublistView(await font.readAsBytes())));
      await loader.load();
    }
  });

  Future<void> mount(WidgetTester tester, FakePointsRepository repository,
      {double width = 390, double scale = 1, GlobalKey? boundary}) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'JovxQaArabic', colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0F3D32))),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl,
        child: MediaQuery(data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale)), child: child!)),
      home: RepaintBoundary(key: boundary, child: PointsScreen(repository: repository)),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> rewardVisible(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.byKey(const Key('redeem-voucher')), 280,
      scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('build/qa').create(recursive: true);
      await File('build/qa/$name.png').writeAsBytes(png!.buffer.asUint8List());
      image.dispose();
    });
  }

  test('all rollout combinations separate earning sources from redemption', () {
    for (final enabled in [false, true]) {
      for (final store in [false, true]) {
        for (final partner in [false, true]) {
          for (final redemption in [false, true]) {
            final view = PointsViewState(PointsSnapshot.fromJson(fixture(
              enabled: enabled, store: store, partner: partner, redemption: redemption)));
            expect(view.storeEarning, enabled && store);
            expect(view.partnerEarning, enabled && partner);
            expect(view.redemptionBlock == null, enabled && redemption);
            expect(view.earningLabel.contains('متوقفة'), !(enabled && (store || partner)));
          }
        }
      }
    }
  });

  test('missing settings are unknown, not a false pause or an open redemption', () {
    final json = fixture()..remove('economy');
    final view = PointsViewState(PointsSnapshot.fromJson(json));
    expect(view.earningLabel, 'تعذر التحقق من حالة كسب النقاط');
    expect(view.rewardBlock(view.data.rewards.single), isNotNull);
  });

  test('seller snapshot fills empty aliases without rescaling public points', () {
    final data = PointsSnapshot.fromJson(fixture());
    expect(data.rows.first.partnerName, 'محمصة فرحان');
    expect(data.rows.first.grossSyp, 510000);
    expect(data.rows.first.points, 51);
    expect(PointsEntry.fromJson({'partner_name': '  ', 'metadata': {'seller': 'محمصة فرحان'}}).partnerName,
      'محمصة فرحان');
  });

  testWidgets('live UAT balance, seller, money and 79 of 200 render in RTL', (tester) async {
    final key = GlobalKey();
    await mount(tester, FakePointsRepository(fixture()), boundary: key);
    expect(find.text('79'), findsOneWidget);
    expect(find.byKey(const Key('points-value')), findsOneWidget);
    await tester.tap(find.byTooltip('تفاصيل النقاط'));
    await tester.pumpAndSettle();
    expect(find.text('نقاط مشتريات المتجر تعمل'), findsOneWidget);
    expect(find.text('نقاط المشتريات متوقفة مؤقتًا'), findsNothing);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('points-history-action')));
    await tester.pumpAndSettle();
    expect(find.text('محمصة فرحان'), findsOneWidget);
    expect(find.text('قيمة الشراء: \u2066510,000\u2069 ل.س'), findsOneWidget);
    expect(tester.widget<Text>(find.text('+51')).textDirection, TextDirection.ltr);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    await capture(tester, key, 'points-v01763-balance-ledger');
    await rewardVisible(tester);
    expect(find.text('جمعت 79 من 200'), findsOneWidget);
    expect(find.text('تحتاج 121 نقطة'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byKey(const Key('reward-progress-voucher'))).value, .395);
    expect(tester.widget<FilledButton>(find.byKey(const Key('redeem-voucher'))).onPressed, isNull);
    expect(find.text('رصيدك غير كافٍ للاستبدال'), findsOneWidget);
    await capture(tester, key, 'points-v01763-reward');
    expect(tester.takeException(), isNull);
  });

  for (final scenario in <String, Map<String, dynamic>>{
    'الاستبدال لصاحب العضوية الأساسية فقط': fixture(balance: 300, family: true),
    'جدّد عضويتك لاستخدام النقاط': fixture(balance: 300, active: false),
    'نفدت المكافأة حاليًا': fixture(balance: 300, stock: 0),
    'الاستبدال متوقف مؤقتًا': fixture(balance: 300, redemption: false),
  }.entries) {
    testWidgets('disabled reward explains ${scenario.key}', (tester) async {
      await mount(tester, FakePointsRepository(scenario.value));
      await rewardVisible(tester);
      expect(tester.widget<Text>(find.byKey(const Key('reward-reason-voucher'))).data, scenario.key);
      expect(tester.widget<FilledButton>(find.byKey(const Key('redeem-voucher'))).onPressed, isNull);
      expect(find.text('جمعت 200 من 200'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('enough points enable confirmation without sending on cancel', (tester) async {
    final repository = FakePointsRepository(fixture(balance: 200));
    await mount(tester, repository);
    await rewardVisible(tester);
    expect(tester.widget<FilledButton>(find.byKey(const Key('redeem-voucher'))).onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('redeem-voucher')));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد الاستبدال'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(repository.redemptions, 0);
  });

  testWidgets('refresh replaces paused flags and failed refresh blocks stale redemption', (tester) async {
    final repository = FakePointsRepository(fixture(balance: 200, store: false, redemption: false));
    await mount(tester, repository);
    await tester.tap(find.byTooltip('تفاصيل النقاط'));
    await tester.pumpAndSettle();
    expect(find.text('نقاط المشتريات متوقفة مؤقتًا'), findsOneWidget);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    repository.value = PointsSnapshot.fromJson(fixture(balance: 200));
    await tester.tap(find.byTooltip('تحديث'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('تفاصيل النقاط'));
    await tester.pumpAndSettle();
    expect(find.text('نقاط مشتريات المتجر تعمل'), findsOneWidget);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    repository.failure = JovxApiException('NETWORK_ERROR');
    await tester.tap(find.byTooltip('تحديث'));
    await tester.pumpAndSettle();
    await rewardVisible(tester);
    expect(tester.widget<Text>(find.byKey(const Key('reward-reason-voucher'))).data,
      'حدّث الصفحة للتحقق من إتاحة الاستبدال');
    expect(tester.widget<FilledButton>(find.byKey(const Key('redeem-voucher'))).onPressed, isNull);
    expect(repository.redemptions, 0);
  });

  testWidgets('resuming refreshes live flags and disposal ignores pending response', (tester) async {
    final repository = FakePointsRepository(fixture());
    await mount(tester, repository);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    repository.value = PointsSnapshot.fromJson(fixture(store: false));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(repository.reads, 2);
    await tester.tap(find.byTooltip('تفاصيل النقاط'));
    await tester.pumpAndSettle();
    expect(find.text('نقاط المشتريات متوقفة مؤقتًا'), findsOneWidget);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    repository.pending = Completer<PointsSnapshot>();
    await tester.tap(find.byTooltip('تحديث'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    repository.pending!.complete(repository.value);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('320px and enlarged text keep full reward and ledger readable', (tester) async {
    final key = GlobalKey();
    await mount(tester, FakePointsRepository(fixture()), width: 320, scale: 1.6, boundary: key);
    expect(tester.takeException(), isNull);
    await rewardVisible(tester);
    expect(tester.takeException(), isNull);
    await capture(tester, key, 'points-v01763-large-text');
  });
}

