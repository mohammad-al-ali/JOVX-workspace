import 'dart:async';

import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/network/api_providers.dart';
import '../../../core/storage/member_session_identity.dart';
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
  Future<void> login({required String identifier, required String pin}) =>
      // This app's member area is for card holders here. A partner or staff session
      // is ended and never stored as the member session.
      _signIn(
        identifier,
        pin,
        accepted: 'MEMBER',
        refused: (role) => role == familyMemberRole ? LoginFailureReason.familyAccount : LoginFailureReason.notAMember,
      );

  @override
  Future<void> familyLogin({required String phone, required String pin}) =>
      _signIn(phone, pin, accepted: familyMemberRole, refused: (_) => LoginFailureReason.notAFamilyAccount);

  /// Signs in and stores the session only when the account has the [accepted] role;
  /// any other session is ended on the server at once and reported as [refused].
  Future<void> _signIn(
    String identifier,
    String pin, {
    required String accepted,
    required LoginFailureReason Function(String? role) refused,
  }) async {
    final generation = _sessions.memberGeneration;
    final previous = await _sessions.readMember();
    final LoginResult result;
    try {
      result = await _api.authController.login(body: Login(username: identifier, password: pin));
    } on DioException catch (error) {
      throw _failure(ApiFailure.from(error));
    }

    final access = result.session?.accessToken ?? '';
    final refresh = result.session?.refreshToken ?? '';
    if (access.isEmpty || refresh.isEmpty) throw const LoginFailure(LoginFailureReason.unknown);

    final role = result.account?.role;
    if (role != accepted) {
      await _revoke(refresh);
      throw LoginFailure(refused(role));
    }

    final session = StoredSession(accessToken: access, refreshToken: refresh, expiresAt: result.session?.expiresAt);
    await _sessions.writeMember(session, expectedGeneration: generation);
    if (_sessions.memberGeneration != generation || _sessions.currentMember?.accessToken != access) {
      await _revoke(refresh);
      throw const LoginFailure(LoginFailureReason.sessionChanged);
    }

    // The session this sign-in replaced is no longer reachable from the device:
    // end it on the server too. Only now that the new one is stored, never the
    // new one, and never a legacy (non-Spring) session. Best effort: for the
    // same account the server already revoked it at login.
    if (previous != null && isSpringMemberSession(previous) && previous.refreshToken != refresh) {
      unawaited(_revoke(previous.refreshToken));
    }
  }

  @override
  Future<void> logout() async {
    try {
      final session = await _sessions.readMember();
      // Only a Spring session is known to this server; nothing else is sent to it.
      if (session != null && isSpringMemberSession(session)) await _revoke(session.refreshToken);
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
    // The server's error code decides (AuthFailure, AttemptLimiter and ApiErrors in the
    // backend's security module). The status is only a fallback for an answer without a
    // known code, and a 400 that is not a validation failure is never "wrong PIN".
    return switch (failure.code) {
      'INVALID_CREDENTIALS' => const LoginFailure(LoginFailureReason.invalidCredentials),
      // The identifier or PIN is not even well formed.
      'INVALID_REQUEST' || 'INVALID_PHONE_NUMBER' => const LoginFailure(LoginFailureReason.invalidCredentials),
      'ACCOUNT_LOCKED' => LoginFailure(LoginFailureReason.locked, retryAfter: failure.retryAfter),
      'RATE_LIMITED' => LoginFailure(LoginFailureReason.rateLimited, retryAfter: failure.retryAfter),
      _ => switch (failure.status) {
          401 => const LoginFailure(LoginFailureReason.invalidCredentials),
          423 => LoginFailure(LoginFailureReason.locked, retryAfter: failure.retryAfter),
          429 => LoginFailure(LoginFailureReason.rateLimited, retryAfter: failure.retryAfter),
          _ => const LoginFailure(LoginFailureReason.unknown),
        },
    };
  }
}
