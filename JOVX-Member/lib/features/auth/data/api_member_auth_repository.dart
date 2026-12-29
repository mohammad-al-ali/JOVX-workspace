import 'dart:async';

import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/network/api_providers.dart';
import '../../../core/storage/member_session_identity.dart';
import '../../../core/storage/session_store.dart';
import '../domain/member_auth_repository.dart';

/// [MemberAuthRepository] on the Spring API (`/api/v1/auth/*` and `/api/v1/member/card-login`).
final class ApiMemberAuthRepository implements MemberAuthRepository {
  ApiMemberAuthRepository({JovxApi? api, SessionStore? sessions})
      : _injectedApi = api,
        _sessions = sessions ?? SessionStore();

  final JovxApi? _injectedApi;
  final SessionStore _sessions;

  JovxApi get _api => _injectedApi ?? appContainer.read(jovxApiProvider);

  static const _partnerRoles = {'PARTNER', 'PARTNER_EMPLOYEE'};

  @override
  Future<SignedInAccount> login({required String identifier, required String pin}) async {
    // One request for everyone: the role in the answer decides where the session goes
    // (card holder and family member: member area; partner and employee: partner area).
    // A staff session is ended at once and never stored, and the refusal does not say
    // what kind of account it was.
    return _signIn(
      () => _api.authController.login(body: Login(username: identifier, password: pin)),
      accepted: const {'MEMBER', familyMemberRole, 'PARTNER', 'PARTNER_EMPLOYEE'},
      refused: (_) => LoginFailureReason.notAMember,
    );
  }

  @override
  Future<void> familyLogin({required String phone, required String pin}) async {
    await _signIn(
      () => _api.authController.login(body: Login(username: phone, password: pin)),
      accepted: const {familyMemberRole},
      refused: (_) => LoginFailureReason.notAFamilyAccount,
    );
  }

  @override
  Future<SignedInAccount> cardLogin({required String cardCode, required String pin}) => _signIn(
        () => _api.memberCardSignInController.cardLogin(body: CardLoginRequest(cardCode: cardCode, pin: pin)),
        accepted: const {'MEMBER'},
        refused: (_) => LoginFailureReason.notAMember,
      );

  /// Signs in and stores the session only when the account has one of the [accepted] roles;
  /// any other session is ended on the server at once and reported as [refused].
  Future<SignedInAccount> _signIn(
    Future<LoginResult> Function() request, {
    required Set<String> accepted,
    required LoginFailureReason Function(String? role) refused,
  }) async {
    final generation = _sessions.memberGeneration;
    final previous = await _sessions.readMember();
    final LoginResult result;
    try {
      result = await request();
    } on DioException catch (error) {
      throw _failure(ApiFailure.from(error));
    }

    final access = result.session?.accessToken ?? '';
    final refresh = result.session?.refreshToken ?? '';
    if (access.isEmpty || refresh.isEmpty) throw const LoginFailure(LoginFailureReason.unknown);

    final role = result.account?.role;
    if (role == null || !accepted.contains(role)) {
      await _revoke(refresh);
      throw LoginFailure(refused(role));
    }

    final session = StoredSession(accessToken: access, refreshToken: refresh, expiresAt: result.session?.expiresAt);
    if (_partnerRoles.contains(role)) {
      final generation = _sessions.partnerGeneration;
      final previousPartner = await _sessions.readPartner();
      await _sessions.writePartner(session, expectedGeneration: generation);
      if (_sessions.partnerGeneration != generation || _sessions.currentPartner?.accessToken != access) {
        await _revoke(refresh);
        throw const LoginFailure(LoginFailureReason.sessionChanged);
      }
      if (previousPartner != null && isSpringSession(previousPartner) && previousPartner.refreshToken != refresh) {
        unawaited(_revoke(previousPartner.refreshToken));
      }
      return SignedInAccount.partner;
    }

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
    return SignedInAccount.member;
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
      'CARD_SUSPENDED' => const LoginFailure(LoginFailureReason.cardSuspended),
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
