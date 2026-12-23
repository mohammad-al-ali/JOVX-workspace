import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_store_screen.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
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
}
