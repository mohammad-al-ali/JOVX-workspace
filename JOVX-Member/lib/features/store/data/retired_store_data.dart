import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every key the retired Supabase Store wrote started with this. Nothing new
/// may use the prefix: [clearRetiredStoreData] would remove it.
const retiredStoreKeyPrefix = 'jovx.store.';

const _clearedKey = 'jovx.retired_store_data.cleared.v1';

/// Removes what the retired Supabase Store (cart, checkout, orders) kept on
/// the device. Nothing reads it any more.
///
/// Once: the cart, the catalog copy and the delivery choices in the
/// preferences, and the first delivery address key in secure storage. A
/// failure leaves the mark unset, so the next start tries again.
///
/// On every start with a signed-in member: that member's delivery address and
/// unfinished checkout keys in secure storage, which were named after
/// [memberIdentity]. Another account's stay until it signs in here again.
///
/// Secure storage is only told to delete named keys. Reading all of it is not
/// an option: on Android one entry that cannot be decrypted makes the plugin
/// erase every entry (`resetOnError`), sign-ins included.
Future<void> clearRetiredStoreData({
  String? memberIdentity,
  FlutterSecureStorage secure = const FlutterSecureStorage(),
}) async {
  try {
    final identity = memberIdentity ?? '';
    if (identity.isNotEmpty) {
      final account = base64Url.encode(utf8.encode(identity));
      await secure.delete(key: '${retiredStoreKeyPrefix}address.v2.$account');
      await secure.delete(key: '${retiredStoreKeyPrefix}checkout.v2.$account');
    }
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_clearedKey) ?? false) return;
    for (final key in preferences.getKeys().toList()) {
      if (key.startsWith(retiredStoreKeyPrefix)) await preferences.remove(key);
    }
    await secure.delete(key: '${retiredStoreKeyPrefix}address.v1');
    await preferences.setBool(_clearedKey, true);
  } catch (_) {}
}
