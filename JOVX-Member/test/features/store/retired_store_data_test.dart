import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/store/data/retired_store_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('what the retired Store kept on the device is removed, once', () async {
    SharedPreferences.setMockInitialValues({
      'jovx.store.cart.v1': '{"p1":2}',
      'jovx.store.catalog.v2': '[]',
      'jovx.store.analytics.session.v1': 'st-1',
      'jovx_saved_discovery_location_v1': '33.5,36.3',
    });
    FlutterSecureStorage.setMockInitialValues({
      'jovx.store.address.v1': '{"street":"x"}',
      'jovx.store.checkout.v2.bWVtYmVy': '{}',
      'jovx.session.member': 'kept',
    });

    await clearRetiredStoreData();

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getKeys().where((key) => key.startsWith('jovx.store.')),
      isEmpty,
    );
    expect(
      preferences.getString('jovx_saved_discovery_location_v1'),
      '33.5,36.3',
      reason: 'only the retired Store keys go',
    );
    const secure = FlutterSecureStorage();
    expect(await secure.readAll(), {'jovx.session.member': 'kept'});

    // A later start does not read the secure storage again.
    await secure.write(key: 'jovx.store.address.v1', value: 'later');
    await clearRetiredStoreData();
    expect(await secure.read(key: 'jovx.store.address.v1'), 'later');
  });
}
