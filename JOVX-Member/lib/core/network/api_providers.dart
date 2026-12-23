import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../config/api_config.dart';
import 'member_session_token_store.dart';
import 'partner_session_token_store.dart';

/// Bridge for code not under Riverpod yet; remove when `JovxController` migrates.
///
/// The app's single provider container. `main` mounts it, and `JovxController`
/// and its repositories read the same instances from it, so the whole process
/// shares one HTTP client and one refresh. New code takes a `Ref`, never this.
final ProviderContainer appContainer = ProviderContainer();

/// Where API session tokens are persisted. Override in tests.
final tokenStoreProvider = Provider<TokenStore>((ref) => MemberSessionTokenStore());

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

/// Where the partner's API session is persisted (its own slot). Override in tests.
final partnerTokenStoreProvider = Provider<TokenStore>((ref) => PartnerSessionTokenStore());

/// Increments every time the partner's server session can no longer be refreshed.
final partnerSessionExpiredProvider =
    NotifierProvider<SessionExpiredNotifier, int>(SessionExpiredNotifier.new);

/// The HTTP client for the Spring API carrying the partner session. Separate from
/// [apiDioProvider] so a member and a partner signed in on one phone never share tokens.
/// A refresh the server rejects clears the partner session and signals
/// [partnerSessionExpiredProvider]; the app then returns to sign-in.
final partnerApiDioProvider = Provider<Dio>((ref) {
  final dio = createJovxDio(
    baseUrl: ApiConfig.baseUrl,
    tokens: ref.watch(partnerTokenStoreProvider),
    onSessionExpired: () => ref.read(partnerSessionExpiredProvider.notifier).signal(),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// The generated API with the partner session. Partner-mode repositories depend on this.
final partnerJovxApiProvider = Provider<JovxApi>((ref) => JovxApi(ref.watch(partnerApiDioProvider)));
