import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Removes the retired customer-initiated request draft after upgrading.
class CardAccessRequestStore {
  const CardAccessRequestStore();
  static const _storage = FlutterSecureStorage();
  static const _key = 'jovx.card_access_request.v1';
  Future<void> clear() => _storage.delete(key: _key);
}
