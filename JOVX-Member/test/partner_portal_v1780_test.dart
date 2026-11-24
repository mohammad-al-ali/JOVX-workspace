import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_models.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_dashboard_screen.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_activity_panel.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_wallet_screen.dart';

class PortalRepository extends PartnerRepository {
  bool pending = false;
  @override
  Future<PartnerDashboardData> dashboard({int transactionLimit = 12}) async =>
      PartnerDashboardData(
        me: PartnerMe.fromJson({
          'active_assignment': {
            'role': 'owner',
            'partner': {'id': 'p', 'name': 'متجر التجربة'},
            'branch': {'name': 'الحسكة'},
          },
        }),
        stats: const PartnerBusinessStats.empty(),
      );
  @override
  Future<Map<String, dynamic>?> pendingTransaction() async =>
      pending ? {'id': 'pending'} : null;
  @override
  Future<Map<String, dynamic>> weeklyActivity() async => {
    'week_start': '2026-11-07',
    'week_end': '2026-11-13',
    'sales': 3,
    'buyers': 2,
    'views': 18,
    'points': 12,
    'revenue_syp': 300,
    'days': [],
  };
  @override
  Future<Map<String, dynamic>> productSalesSnapshot() async => {
    'wallets': [
      {'partner_id': 'p', 'balance_points': 2000},
    ],
    'partners': [
      {'id': 'p', 'name': 'متجر التجربة'},
    ],
    'product_views_total': 170,
  };
  @override
  Future<Map<String, dynamic>> storeSnapshot() async => {
    'products': [],
    'sellers': [],
  };
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  Future<void> open(WidgetTester tester, PortalRepository repo) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final font = FontLoader('IBMPlexSansArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'));
    await font.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerDashboardScreen(repository: repo),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'wallet leads activity tab and topup opens existing wallet flow',
    (tester) async {
      await open(tester, PortalRepository());
      expect(find.text('2000 نقطة'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('partner-points-hero'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('partner-primary-scan'))).dy,
        ),
      );

      final harvest = tester.getCenter(find.text('حصاد النشاطات'));
      final profile = tester.getCenter(find.text('ملف الشريك'));
      expect(profile.dx, lessThan(harvest.dx));
      await tester.tap(find.byKey(const Key('partner-topup')));
      await tester.pumpAndSettle();
      expect(find.byType(PartnerWalletScreen), findsOneWidget);
    },
  );
  testWidgets('pending sale remains blocked when switching tabs', (
    tester,
  ) async {
    await open(tester, PortalRepository()..pending = true);
    await tester.tap(find.text('المنتجات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حصاد النشاطات'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('partner-primary-scan')))
          .onPressed,
      isNull,
    );
    expect(find.text('2000 نقطة'), findsOneWidget);
  });
  testWidgets(
    'wallet unknown balance is not zero; narrow screen supports large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 700),
              textScaler: TextScaler.linear(1.6),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                child: PartnerPointsHero(
                  snapshot: null,
                  loading: false,
                  error: '',
                  onTopup: () {},
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('0 نقطة'), findsNothing);
      expect(find.text('الرصيد غير متاح'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
