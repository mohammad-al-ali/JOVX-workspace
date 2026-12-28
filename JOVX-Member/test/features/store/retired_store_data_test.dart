// The secure storage test platform is reached through the plugin's interface package.
// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/store/data/retired_store_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _account(String identity) => base64Url.encode(utf8.encode(identity));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('what the retired Store kept on the device is removed', () async {
    SharedPreferences.setMockInitialValues({
      'jovx.store.cart.v1': '{"p1":2}',
      'jovx.store.catalog.v2': '[]',
      'jovx.store.analytics.session.v1': 'st-1',
      'jovx_saved_discovery_location_v1': '33.5,36.3',
    });
    FlutterSecureStorage.setMockInitialValues({
      'jovx.store.address.v1': '{"street":"x"}',
      'jovx.store.address.v2.${_account('member-1')}': '{"street":"y"}',
      'jovx.store.checkout.v2.${_account('member-1')}': '{}',
      'jovx.store.address.v2.${_account('member-2')}': '{"street":"z"}',
      'jovx.session.member': 'kept',
    });

    await clearRetiredStoreData(memberIdentity: 'member-1');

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
    expect(await secure.readAll(), {
      'jovx.store.address.v2.${_account('member-2')}': '{"street":"z"}',
      'jovx.session.member': 'kept',
    }, reason: "another account's keys wait for its own sign-in");

    // A later start with the other member signed in removes that one's keys
    // and leaves the once-only part alone.
    await secure.write(key: 'jovx.store.address.v1', value: 'later');
    await clearRetiredStoreData(memberIdentity: 'member-2');
    expect(await secure.readAll(), {
      'jovx.store.address.v1': 'later',
      'jovx.session.member': 'kept',
    });
  });

  test('without a signed-in member only the once-only part is removed', () async {
    SharedPreferences.setMockInitialValues({'jovx.store.cart.v1': '{}'});
    FlutterSecureStorage.setMockInitialValues({
      'jovx.store.address.v1': '{}',
      'jovx.store.checkout.v2.${_account('member-1')}': '{}',
    });

    await clearRetiredStoreData();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getKeys(), isNot(contains('jovx.store.cart.v1')));
    expect(await const FlutterSecureStorage().readAll(), {
      'jovx.store.checkout.v2.${_account('member-1')}': '{}',
    });
  });

  test('the sign-in survives a device where reading everything erases it', () async {
    SharedPreferences.setMockInitialValues({});
    final device = _ErasingOnReadAll({
      'jovx.store.address.v1': '{}',
      'jovx.session.member': 'kept',
    });
    FlutterSecureStoragePlatform.instance = device;

    await clearRetiredStoreData(memberIdentity: 'member-1');

    expect(device.data, {'jovx.session.member': 'kept'});
  });
}

/// On Android one entry that cannot be decrypted makes a read of everything
/// erase every entry, sign-ins included (flutter_secure_storage resetOnError).
class _ErasingOnReadAll extends TestFlutterSecureStoragePlatform {
  _ErasingOnReadAll(super.data);

  @override
  Future<Map<String, String>> readAll({required Map<String, String> options}) async {
    data.clear();
    return {};
  }
}
