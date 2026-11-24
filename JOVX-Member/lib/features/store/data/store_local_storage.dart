import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/store_models.dart';
import '../../../core/storage/session_store.dart';

class StoreLocalSnapshot {
  final Map<String, int> cart;
  final StoreAddress address;
  final Map<String, String> delivery;
  final String sessionId;

  const StoreLocalSnapshot({
    required this.cart,
    required this.address,
    required this.delivery,
    required this.sessionId,
  });
}

/// Non-sensitive store state that can be restored without touching
/// platform-backed secure storage. Keeping this split from [StoreAddress]
/// lets the catalog and visible store chrome boot immediately.
class StoreFastLocalSnapshot {
  final Map<String, int> cart;
  final Map<String, String> delivery;
  final String sessionId;

  const StoreFastLocalSnapshot({
    required this.cart,
    required this.delivery,
    required this.sessionId,
  });
}


class StoreCatalogLocalSnapshot {
  final List<StoreProduct> products;
  final DateTime? savedAt;

  const StoreCatalogLocalSnapshot({
    required this.products,
    required this.savedAt,
  });
}

class StoreLocalStorage {
  final String? Function() accountIdentity;
  StoreLocalStorage({String? Function()? accountIdentity})
      : accountIdentity = accountIdentity ?? (() => SessionManager.instance.memberIdentity);

  String? _personalKey(String kind) {
    final identity = accountIdentity();
    if (identity == null || identity.isEmpty) return null;
    return 'jovx.store.$kind.v2.${base64Url.encode(utf8.encode(identity))}';
  }

  Future<String> checkoutKey(String fingerprint, String Function() create) async {
    final key = _personalKey('checkout');
    if (key == null) throw StateError('STORE_ACCOUNT_REQUIRED');
    final raw = await _secure.read(key: key);
    final attempts = raw == null ? <String, dynamic>{} :
        Map<String, dynamic>.from(jsonDecode(raw) as Map);
    final existing = attempts[fingerprint];
    if (existing is String && existing.isNotEmpty) return existing;
    final next = create();
    attempts[fingerprint] = next;
    // Persist before sending. Never evict an uncertain order attempt on a timer.
    await _secure.write(key: key, value: jsonEncode(attempts));
    return next;
  }

  Future<void> completeCheckout(String fingerprint) async {
    final key = _personalKey('checkout');
    if (key == null) return;
    final raw = await _secure.read(key: key);
    if (raw == null) return;
    final attempts = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    attempts.remove(fingerprint);
    await _secure.write(key: key, value: jsonEncode(attempts));
  }
  static const _cartKey = 'jovx.store.cart.v1';
  static const _addressKey = 'jovx.store.address.v1';
  static const _deliveryKey = 'jovx.store.delivery.v1';
  static const _sessionKey = 'jovx.store.analytics.session.v1';
  static const _catalogKey = 'jovx.store.catalog.v2';
  static const _catalogSavedAtKey = 'jovx.store.catalog.saved_at.v2';
  static const _catalogRetention = Duration(days: 30);
  static const _secure = FlutterSecureStorage();

  /// Restores only cheap/non-sensitive store state. This path intentionally
  /// avoids FlutterSecureStorage so it can run in parallel with catalog boot.
  Future<StoreFastLocalSnapshot> loadFast() async {
    final prefs = await SharedPreferences.getInstance();
    final cart = <String, int>{};
    final delivery = <String, String>{};

    try {
      final raw = jsonDecode(prefs.getString(_cartKey) ?? '{}');
      if (raw is Map) {
        for (final entry in raw.entries) {
          final qty = (entry.value as num?)?.toInt() ?? 0;
          if (qty > 0) cart[entry.key.toString()] = qty;
        }
      }
    } catch (_) {}

    try {
      final raw = jsonDecode(prefs.getString(_deliveryKey) ?? '{}');
      if (raw is Map) {
        for (final entry in raw.entries) {
          final method = entry.value.toString();
          if (method == 'pickup' || method == 'delivery') {
            delivery[entry.key.toString()] = method;
          }
        }
      }
    } catch (_) {}

    var sessionId = prefs.getString(_sessionKey) ?? '';
    if (sessionId.isEmpty) {
      sessionId = 'st-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
      await prefs.setString(_sessionKey, sessionId);
    }

    return StoreFastLocalSnapshot(
      cart: cart,
      delivery: delivery,
      sessionId: sessionId,
    );
  }

  /// Secure delivery address is deliberately isolated from the fast store boot.
  /// Legacy SharedPreferences data is migrated once, without delaying catalog UI.
  Future<StoreAddress> loadAddress() async {
    final key = _personalKey('address');
    if (key == null) return const StoreAddress();
    try {
      final prefs = await SharedPreferences.getInstance();
      // The old unscoped address has no provable owner; do not assign it to
      // whichever account happens to log in first after the update.
      await prefs.remove(_addressKey);
      await _secure.delete(key: _addressKey);
      final addressRaw = await _secure.read(key: key);
      final raw = jsonDecode(addressRaw ?? '{}');
      if (raw is Map) {
        return StoreAddress.fromJson(Map<String, dynamic>.from(raw));
      }
    } catch (_) {}
    return const StoreAddress();
  }

  /// Compatibility helper for callers that genuinely need the complete snapshot.
  Future<StoreLocalSnapshot> load() async {
    final results = await Future.wait<Object>([loadFast(), loadAddress()]);
    final fast = results[0] as StoreFastLocalSnapshot;
    final address = results[1] as StoreAddress;
    return StoreLocalSnapshot(
      cart: fast.cart,
      address: address,
      delivery: fast.delivery,
      sessionId: fast.sessionId,
    );
  }

  Future<void> saveCart(Map<String, int> cart) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cartKey, jsonEncode(cart));
  }

  Future<void> saveAddress(StoreAddress address) async {
    final key = _personalKey('address');
    if (key == null) return;
    await _secure.write(
      key: key,
      value: jsonEncode(address.toJson()),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_addressKey);
  }

  Future<void> saveDelivery(Map<String, String> delivery) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_deliveryKey, jsonEncode(delivery));
  }

  Future<StoreCatalogLocalSnapshot?> loadCatalog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_catalogKey);
      final savedAtMs = prefs.getInt(_catalogSavedAtKey);
      if (raw == null || raw.isEmpty || savedAtMs == null) return null;

      final savedAt = DateTime.fromMillisecondsSinceEpoch(savedAtMs);
      final age = DateTime.now().difference(savedAt);
      if (!age.isNegative && age > _catalogRetention) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      final products = decoded
          .whereType<Map>()
          .map((row) => StoreProduct.fromJson(Map<String, dynamic>.from(row)))
          .where((product) => product.id.isNotEmpty && product.status == 'published')
          .toList();
      if (products.isEmpty) return null;
      return StoreCatalogLocalSnapshot(products: products, savedAt: savedAt);
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveCatalog(List<StoreProduct> products) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final catalogSaved = await prefs.setString(
        _catalogKey,
        jsonEncode(products.map((product) => product.toJson()).toList()),
      );
      final timestampSaved = await prefs.setInt(
        _catalogSavedAtKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      return catalogSaved && timestampSaved;
    } catch (_) {
      // The store remains usable from memory/network if local persistence fails.
      return false;
    }
  }
}
