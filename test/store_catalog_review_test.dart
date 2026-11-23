import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/store/data/store_repository.dart';
import 'package:jovx_flutter_clean/features/store/data/store_local_storage.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_search.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_controller.dart';

class CatalogFixture extends StoreRepository {
  List<StoreProduct> rows = [];
  bool emptyCache = false;
  int calls = 0;
  @override
  Future<List<StoreProduct>> catalog({bool force = false}) async {
    calls++;
    lastCatalogFromCache = emptyCache && !force;
    return lastCatalogFromCache ? [] : rows;
  }
  @override
  Future<void> trackEvent(String eventType, {String productCode = '',
      String sessionId = '', Map<String, dynamic> metadata = const {}}) async {}
}

class LocalFixture extends StoreLocalStorage {
  @override
  Future<StoreFastLocalSnapshot> loadFast() async => const StoreFastLocalSnapshot(
      cart: {}, delivery: {}, sessionId: 'test');
  @override
  Future<StoreAddress> loadAddress() async => const StoreAddress();
  @override
  Future<void> saveCart(Map<String, int> cart) async {}
}

StoreProduct product({String name = 'خبز', int stock = 5, int price = 100}) =>
    StoreProduct.fromJson({
      'id': 'bread', 'name': name, 'stock': stock, 'price': price,
      'description': name, 'status': 'active',
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Arabic search tolerates accents, hamza and word order', () {
    expect(matchesStoreSearch('أرز أبيض', 'ابيض ارز'), isTrue);
    expect(matchesStoreSearch('قَهْوَة', 'قهوة'), isTrue);
    expect(matchesStoreSearch('خبز', 'ارز'), isFalse);
    expect(matchesStoreSearch('خبز', ''), isTrue);
  });

  test('background refresh applies text-only changes and explains stock changes', () async {
    final app = JovxController();
    final repo = CatalogFixture()..rows = [product()];
    final store = JovxStoreController(app: app, repository: repo, local: LocalFixture());
    addTearDown(store.dispose);
    addTearDown(app.dispose);

    await store.loadCatalog();
    repo.rows = [product(name: 'خبز جديد')];
    await store.revalidateCatalog();
    expect(store.products.single.name, 'خبز جديد');

    store.cart = {'bread': 4};
    repo.rows = [product(name: 'خبز جديد', stock: 2, price: 120)];
    await store.revalidateCatalog();
    expect(store.cart['bread'], 2);
    expect(store.cartAdjustmentMessage, contains('كمية'));
    expect(store.cartAdjustmentMessage, contains('سعر'));

    store.dismissCartAdjustment();
    repo.rows = [];
    await store.revalidateCatalog();
    expect(store.cart, isEmpty);
    expect(store.cartAdjustmentMessage, contains('أُزيل'));
  });
  test('empty cached catalog refreshes but a cold network load is not duplicated', () async {
    final app = JovxController();
    addTearDown(app.dispose);
    for (final cached in [true, false]) {
      final repo = CatalogFixture()..rows = [product()]..emptyCache = cached;
      final store = JovxStoreController(app: app, repository: repo, local: LocalFixture());
      addTearDown(store.dispose);
      await store.openCatalog();
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, cached ? 2 : 1);
      expect(store.products, hasLength(1));
    }
  });

  test('successful background refresh clears an earlier error even for empty data', () async {
    final app = JovxController();
    final store = JovxStoreController(app: app, repository: CatalogFixture(), local: LocalFixture());
    addTearDown(app.dispose);
    addTearDown(store.dispose);
    store.catalogError = 'NETWORK_ERROR';
    await store.revalidateCatalog();
    expect(store.catalogError, isEmpty);
  });

}
