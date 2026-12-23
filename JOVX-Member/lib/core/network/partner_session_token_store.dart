import 'package:jovx_api_client/jovx_api_client.dart';

import '../storage/member_session_identity.dart';
import '../storage/session_store.dart';

/// The partner session kept by [SessionStore] (its own slot, separate from the
/// member's), seen as the API client's token store.
///
/// Only a Spring session exists for the API client. A session left by a build
/// that signed partners in through Supabase is never sent to the Spring server
/// and never cleared from here; the partner sign-in screen drops it locally.
final class PartnerSessionTokenStore implements TokenStore {
  PartnerSessionTokenStore([SessionStore? sessions]) : _sessions = sessions ?? SessionStore();

  final SessionStore _sessions;

  @override
  Future<AuthTokens?> read() async {
    final session = await _sessions.readPartner();
    if (session == null || !isSpringSession(session)) return null;
    return AuthTokens(accessToken: session.accessToken, refreshToken: session.refreshToken);
  }

  @override
  Future<void> write(AuthTokens tokens) => _sessions.writePartner(
        StoredSession(accessToken: tokens.accessToken, refreshToken: tokens.refreshToken),
      );

  @override
  Future<void> clear() => _sessions.clearPartner();
}
