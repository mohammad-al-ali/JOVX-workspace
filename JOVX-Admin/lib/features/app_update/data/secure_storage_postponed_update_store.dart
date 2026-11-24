import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/app_update.dart';

/// [PostponedUpdateStore] in the storage Admin already uses (it has no preferences plugin).
final class SecureStoragePostponedUpdateStore implements PostponedUpdateStore {
  const SecureStoragePostponedUpdateStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'jovx.admin.app_update.postponed_build';
  final FlutterSecureStorage _storage;

  @override
  Future<int> read() async => int.tryParse(await _storage.read(key: _key) ?? '') ?? 0;

  @override
  Future<void> write(int buildNumber) => _storage.write(key: _key, value: '$buildNumber');
}
