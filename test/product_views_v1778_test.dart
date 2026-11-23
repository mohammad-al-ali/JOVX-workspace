import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/store/data/store_repository.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_controller.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_modern_widgets.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_wallet_screen.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_store_screen.dart';

class ViewRepository extends StoreRepository {
  int calls = 0;
  int? result = 101;
  @override
  Future<int?> recordProductView(String code, String session) async {
    calls++;
    return result;
  }
}

class PartnerViewsRepository extends PartnerRepository {
  @override
  Future<Map<String, dynamic>> storeSnapshot() async => {
    'product_views_total': 370,
    'sellers': [
      {'id': 'seller', 'name': 'متجري', 'can_manage': true},
    ],
    'products': [
      {
        'id': 'a',
        'seller_id': 'seller',
        'name': 'شاورما',
        'status': 'published',
        'review_state': 'approved',
        'view_count': 100,
        'stock_qty': 5,
      },
      {
        'id': 'b',
        'seller_id': 'seller',
        'name': 'عصير',
        'status': 'published',
        'review_state': 'approved',
        'view_count': 200,
        'stock_qty': 4,
      },
    ],
  };
}

class WalletRepository extends PartnerRepository {
  final requests = <Map<String, dynamic>>[];
  int calls = 0;
  @override
  Future<Map<String, dynamic>> productSalesSnapshot() async => {
    'partners': [
      {'id': 'p', 'name': 'متجري'},
    ],
    'wallets': [
      {'partner_id': 'p', 'balance_points': 2000},
    ],
    'topup_requests': requests,
  };
  @override
  Future<Map<String, dynamic>> requestWalletTopup(
    Map<String, dynamic> body,
  ) async {
    calls++;
    final request = {...body, 'status': 'pending', 'created_at': '2026-11-06'};
    requests.add(request);
    return {'ok': true, 'request': request};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  test('views and per-unit rewards survive catalog serialization', () {
    final p = StoreProduct.fromJson({
      'id': 'x',
      'viewCount': 1234,
      'specs': {'partner_reward_points': 7},
    });
    final restored = StoreProduct.fromJson(p.toJson());
    expect(restored.viewCount, 1234);
    expect(restored.rewardPoints, 7);
    expect(StoreProduct.fromJson({'view_count': '9'}).viewCount, 9);
    expect(StoreProduct.fromJson({}).viewCount, 0);
  });
  test(
    'views change only after server acknowledgement; every reopening records once',
    () async {
      final app = JovxController();
      final repo = ViewRepository();
      final store = JovxStoreController(app: app, repository: repo);
      final p = StoreProduct.fromJson({'id': 'x', 'viewCount': 100});
      expect(store.viewCountFor(p), 100);
      expect(repo.calls, 0);
      await store.trackProductView('x');
      expect(store.viewCountFor(p), 101);
      repo.result = 102;
      await store.trackProductView('x');
      expect(repo.calls, 2);
      expect(store.viewCountFor(p), 102);
      repo.result = null;
      await store.trackProductView('x');
      expect(store.viewCountFor(p), 102);
      repo.result = 101;
      await store.trackProductView('x');
      expect(store.viewCountFor(p), 102);
      store.dispose();
      app.dispose();
    },
  );
  test('member logout returns to login gate', () async {
    final app = JovxController();
    await app.logout();
    expect(app.loggedIn, false);
    expect(app.guest, false);
    app.dispose();
  });
  testWidgets(
    'partner all-time views remain unchanged when filtering products',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PartnerStoreScreen(repository: PartnerViewsRepository()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('370'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'شاورما');
      await tester.pumpAndSettle();
      expect(find.text('370'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('customer product card displays points and views', (
    tester,
  ) async {
    final app = JovxController();
    final store = JovxStoreController(app: app, repository: ViewRepository());
    final product = StoreProduct.fromJson({
      'id': 'p',
      'name': 'شاورما',
      'seller': 'متجري',
      'sellerType': 'partner',
      'viewCount': 123,
      'stock': 0,
      'price': 100,
      'specs': {'partner_reward_points': 7},
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 180,
              height: 340,
              child: JovxStoreProductCard(
                product: product,
                store: store,
                onFavorite: (_) async {},
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('تكسب 7 نقطة'), findsOneWidget);
    expect(find.text('123'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    store.dispose();
    app.dispose();
  });
  testWidgets(
    'wallet request leaves balance unchanged and blocks repeated submit',
    (tester) async {
      final repository = WalletRepository();
      await tester.pumpWidget(
        MaterialApp(home: PartnerWalletScreen(repository: repository)),
      );
      await tester.pumpAndSettle();
      expect(find.text('رصيد نقاطي: 2000 نقطة'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '150');
      await tester.tap(find.text('إرسال طلب شحن المحفظة بالنقاط'));
      await tester.pumpAndSettle();
      expect(repository.calls, 1);
      expect(repository.requests.single['points'], 150);
      expect(find.text('رصيد نقاطي: 2000 نقطة'), findsOneWidget);
      expect(find.textContaining('بانتظار تأكيد الإدارة'), findsOneWidget);
      await tester.tap(find.text('إرسال طلب شحن المحفظة بالنقاط'));
      await tester.pumpAndSettle();
      expect(repository.calls, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
