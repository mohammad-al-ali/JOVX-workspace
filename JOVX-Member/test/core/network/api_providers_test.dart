import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import 'package:jovx_flutter_clean/core/config/api_config.dart';
import 'package:jovx_flutter_clean/core/network/api_providers.dart';

class _MemoryTokens implements TokenStore {
  AuthTokens? value;
  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

void main() {
  group('ApiConfig.resolve', () {
    test('uses the defined URL and trims a trailing slash', () {
      expect(ApiConfig.resolve('https://api.example.com/', isDebug: false), 'https://api.example.com');
    });
    test('falls back to the emulator host in debug only', () {
      expect(ApiConfig.resolve('', isDebug: true), 'http://10.0.2.2:18080');
      expect(() => ApiConfig.resolve('', isDebug: false), throwsStateError);
    });
    test('a release build refuses a base URL that is not https', () {
      for (final url in ['http://api.example.com', 'HTTP://api.example.com/', 'api.example.com', 'ftp://x', 'https://']) {
        expect(
          () => ApiConfig.resolve(url, isDebug: false),
          throwsA(isA<StateError>().having((e) => e.message, 'message', contains('https'))),
          reason: url,
        );
      }
      expect(ApiConfig.resolve(' HTTPS://api.example.com ', isDebug: false), 'HTTPS://api.example.com');
    });
    test('a debug build may still use plain http', () {
      expect(ApiConfig.resolve('http://192.168.1.20:18080/', isDebug: true), 'http://192.168.1.20:18080');
    });
  });

  test('the API provider builds on the shared Dio and the injected token store', () {
    final tokens = _MemoryTokens();
    final container = ProviderContainer(overrides: [tokenStoreProvider.overrideWithValue(tokens)]);
    addTearDown(container.dispose);

    final dio = container.read(apiDioProvider);
    expect(dio.options.baseUrl, ApiConfig.baseUrl);
    expect(container.read(jovxApiProvider), isA<JovxApi>());
    expect(container.read(sessionExpiredProvider), 0);
  });
}
