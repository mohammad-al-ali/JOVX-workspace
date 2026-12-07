import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every key the retired Supabase Store wrote started with this. Nothing new
/// may use the prefix: [clearRetiredStoreData] would remove it.
const retiredStoreKeyPrefix = 'jovx.store.';

const _clearedKey = 'jovx.retired_store_data.cleared.v1';

/// Removes, once, what the retired Supabase Store (cart, checkout, orders)
/// kept on the device: the cart, the catalog copy and the delivery choices in
/// the preferences, and the delivery address and unfinished checkout keys in
/// secure storage. Nothing reads them any more.
///
/// A failure leaves the mark unset, so the next start tries again.
Future<void> clearRetiredStoreData({
  FlutterSecureStorage secure = const FlutterSecureStorage(),
}) async {
  try {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_clearedKey) ?? false) return;
    for (final key in preferences.getKeys().toList()) {
      if (key.startsWith(retiredStoreKeyPrefix)) await preferences.remove(key);
    }
    for (final key in (await secure.readAll()).keys.toList()) {
      if (key.startsWith(retiredStoreKeyPrefix)) await secure.delete(key: key);
    }
    await preferences.setBool(_clearedKey, true);
  } catch (_) {}
}
