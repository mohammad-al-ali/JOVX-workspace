import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

/// Keeps the API session tokens in the platform keystore (Android Keystore-backed).
final class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage storage = const FlutterSecureStorage()]) : _storage = storage;

  final FlutterSecureStorage _storage;

  static const _accessKey = 'jovx.api.access_token';
  static const _refreshKey = 'jovx.api.refresh_token';

  @override
  Future<AuthTokens?> read() async {
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return AuthTokens(accessToken: access, refreshToken: refresh);
  }

  @override
  Future<void> write(AuthTokens tokens) async {
    await _storage.write(key: _accessKey, value: tokens.accessToken);
    await _storage.write(key: _refreshKey, value: tokens.refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
