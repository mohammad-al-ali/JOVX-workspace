import 'package:jovx_api_client/jovx_api_client.dart';

import '../storage/session_store.dart';

/// The member session kept by [SessionStore], seen as the API client's token store.
///
/// One place holds the member's tokens: screens that are not migrated yet still
/// read [SessionStore] to know whether a member is signed in.
final class MemberSessionTokenStore implements TokenStore {
  MemberSessionTokenStore([SessionStore? sessions]) : _sessions = sessions ?? SessionStore();

  final SessionStore _sessions;

  @override
  Future<AuthTokens?> read() async {
    final session = await _sessions.readMember();
    if (session == null || session.accessToken.isEmpty || session.refreshToken.isEmpty) return null;
    return AuthTokens(accessToken: session.accessToken, refreshToken: session.refreshToken);
  }

  @override
  Future<void> write(AuthTokens tokens) => _sessions.writeMember(
        StoredSession(accessToken: tokens.accessToken, refreshToken: tokens.refreshToken),
      );

  @override
  Future<void> clear() => _sessions.clearMember();
}
