import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_controller.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('partner checkout ignores stale delivery and only permits pickup', () {
    final app = JovxController(sessions: SessionStore());
    final store = JovxStoreController(app: app);
    StoreProduct product(String fulfillment) => StoreProduct.fromJson({
      'id': 'p', 'name': 'test', 'seller_id': 'partner',
      'fulfillment': fulfillment, 'sellerPickupEnabled': true,
    });
    try {
      final lines = [StoreCartLine(product: product('both'), qty: 1)];
      expect(store.allowedMethods(lines), ['pickup']);
      for (final stale in ['partner_delivery', 'jovx_delivery', 'external_delivery']) {
        store.delivery = {'partner': stale};
        expect(store.selectedMethod('partner', lines), 'pickup');
      }
      expect(store.canOrderProduct(product('delivery')), isFalse);
    } finally {
      store.dispose(); app.dispose();
    }
  });
}
