import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../config/api_config.dart';
import 'secure_token_store.dart';

/// Where API session tokens are persisted. Override in tests.
final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

/// Increments every time the server session can no longer be refreshed.
/// Listen to it to send the user back to sign-in.
final sessionExpiredProvider = NotifierProvider<SessionExpiredNotifier, int>(SessionExpiredNotifier.new);

class SessionExpiredNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void signal() => state++;
}

/// The one HTTP client for the Spring API (bearer, refresh, error mapping).
final apiDioProvider = Provider<Dio>((ref) {
  final dio = createJovxDio(
    baseUrl: ApiConfig.baseUrl,
    tokens: ref.watch(tokenStoreProvider),
    onSessionExpired: () => ref.read(sessionExpiredProvider.notifier).signal(),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// The generated API. Repositories in each feature's `data` layer depend on this, never widgets.
final jovxApiProvider = Provider<JovxApi>((ref) => JovxApi(ref.watch(apiDioProvider)));
