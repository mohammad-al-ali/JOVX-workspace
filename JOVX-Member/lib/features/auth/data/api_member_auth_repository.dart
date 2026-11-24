import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/network/api_providers.dart';
import '../../../core/storage/session_store.dart';
import '../domain/member_auth_repository.dart';

/// [MemberAuthRepository] on the Spring API (`/api/v1/auth/*`).
final class ApiMemberAuthRepository implements MemberAuthRepository {
  ApiMemberAuthRepository({JovxApi? api, SessionStore? sessions})
      : _injectedApi = api,
        _sessions = sessions ?? SessionStore();

  final JovxApi? _injectedApi;
  final SessionStore _sessions;

  JovxApi get _api => _injectedApi ?? appContainer.read(jovxApiProvider);

  @override
  Future<void> login({required String identifier, required String pin}) async {
    final generation = _sessions.memberGeneration;
    final LoginResult result;
    try {
      result = await _api.authController.login(body: Login(username: identifier, password: pin));
    } on DioException catch (error) {
      throw _failure(ApiFailure.from(error));
    }

    final access = result.session?.accessToken ?? '';
    final refresh = result.session?.refreshToken ?? '';
    if (access.isEmpty || refresh.isEmpty) throw const LoginFailure(LoginFailureReason.unknown);

    // This app's member area is for members only. A partner or staff session is
    // ended and never stored as the member session.
    if (result.account?.role != 'MEMBER') {
      await _revoke(refresh);
      throw const LoginFailure(LoginFailureReason.notAMember);
    }

    final session = StoredSession(accessToken: access, refreshToken: refresh, expiresAt: result.session?.expiresAt);
    await _sessions.writeMember(session, expectedGeneration: generation);
    if (_sessions.memberGeneration != generation || _sessions.currentMember?.accessToken != access) {
      await _revoke(refresh);
      throw const LoginFailure(LoginFailureReason.sessionChanged);
    }
  }

  @override
  Future<void> logout() async {
    try {
      final session = await _sessions.readMember();
      if (session != null && session.refreshToken.isNotEmpty) await _revoke(session.refreshToken);
    } on Object {
      // Local sign-out continues; the server session ends at its own deadline.
    }
  }

  Future<void> _revoke(String refreshToken) async {
    try {
      await _api.authController.logout(body: Refresh(refreshToken: refreshToken));
    } on Object {
      // Best effort.
    }
  }

  static LoginFailure _failure(ApiFailure failure) {
    if (failure.isNetwork) return const LoginFailure(LoginFailureReason.network);
    return switch (failure.status) {
      // 400: the identifier or PIN is not even well formed.
      400 || 401 => const LoginFailure(LoginFailureReason.invalidCredentials),
      423 => LoginFailure(LoginFailureReason.locked, retryAfter: failure.retryAfter),
      429 => LoginFailure(LoginFailureReason.rateLimited, retryAfter: failure.retryAfter),
      _ => const LoginFailure(LoginFailureReason.unknown),
    };
  }
}
