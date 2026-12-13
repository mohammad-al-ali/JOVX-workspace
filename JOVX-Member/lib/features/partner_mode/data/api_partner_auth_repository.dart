import 'dart:async';

import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/network/api_providers.dart';
import '../../../core/storage/member_session_identity.dart';
import '../../../core/storage/session_store.dart';
import '../domain/partner_auth_repository.dart';

/// [PartnerAuthRepository] on the Spring API (`/api/v1/auth/*`). The session is
/// stored in the partner slot, never in the member's.
final class ApiPartnerAuthRepository implements PartnerAuthRepository {
  ApiPartnerAuthRepository({JovxApi? api, SessionStore? sessions})
      : _injectedApi = api,
        _sessions = sessions ?? SessionStore();

  static const _partnerRoles = {'PARTNER', 'PARTNER_EMPLOYEE'};

  final JovxApi? _injectedApi;
  final SessionStore _sessions;

  JovxApi get _api => _injectedApi ?? appContainer.read(partnerJovxApiProvider);

  @override
  Future<void> login({required String phone, required String pin}) async {
    final generation = _sessions.partnerGeneration;
    final previous = await _sessions.readPartner();
    final LoginResult result;
    try {
      result = await _api.authController.login(body: Login(username: phone, password: pin));
    } on DioException catch (error) {
      throw _failure(ApiFailure.from(error));
    }

    final access = result.session?.accessToken ?? '';
    final refresh = result.session?.refreshToken ?? '';
    if (access.isEmpty || refresh.isEmpty) throw const PartnerLoginFailure(PartnerLoginFailureReason.unknown);

    // A member, family or staff account is ended on the server at once and never
    // stored as the partner session.
    if (!_partnerRoles.contains(result.account?.role)) {
      await _revoke(refresh);
      throw const PartnerLoginFailure(PartnerLoginFailureReason.notAPartner);
    }

    final session = StoredSession(accessToken: access, refreshToken: refresh, expiresAt: result.session?.expiresAt);
    await _sessions.writePartner(session, expectedGeneration: generation);
    if (_sessions.partnerGeneration != generation || _sessions.currentPartner?.accessToken != access) {
      await _revoke(refresh);
      throw const PartnerLoginFailure(PartnerLoginFailureReason.sessionChanged);
    }

    // The session this sign-in replaced is unreachable from now on: end it too
    // (best effort; the server already revoked it for the same account).
    if (previous != null && isSpringSession(previous) && previous.refreshToken != refresh) {
      unawaited(_revoke(previous.refreshToken));
    }
  }

  @override
  Future<void> logout() async {
    try {
      final session = await _sessions.readPartner();
      // Only a Spring session is known to this server; nothing else is sent to it.
      if (session != null && isSpringSession(session)) await _revoke(session.refreshToken);
    } on Object {
      // Local sign-out continues; the server session ends at its own deadline.
    }
    try {
      await _sessions.clearPartner();
    } on Object {
      // The in-memory session is already gone.
    }
  }

  Future<void> _revoke(String refreshToken) async {
    try {
      await _api.authController.logout(body: Refresh(refreshToken: refreshToken));
    } on Object {
      // Best effort.
    }
  }

  static PartnerLoginFailure _failure(ApiFailure failure) {
    if (failure.isNetwork) return const PartnerLoginFailure(PartnerLoginFailureReason.network);
    // The server's error code decides; the status is only a fallback.
    return switch (failure.code) {
      'INVALID_CREDENTIALS' || 'INVALID_REQUEST' || 'INVALID_PHONE_NUMBER' =>
        const PartnerLoginFailure(PartnerLoginFailureReason.invalidCredentials),
      'ACCOUNT_LOCKED' => PartnerLoginFailure(PartnerLoginFailureReason.locked, retryAfter: failure.retryAfter),
      'RATE_LIMITED' => PartnerLoginFailure(PartnerLoginFailureReason.rateLimited, retryAfter: failure.retryAfter),
      _ => switch (failure.status) {
          401 => const PartnerLoginFailure(PartnerLoginFailureReason.invalidCredentials),
          423 => PartnerLoginFailure(PartnerLoginFailureReason.locked, retryAfter: failure.retryAfter),
          429 => PartnerLoginFailure(PartnerLoginFailureReason.rateLimited, retryAfter: failure.retryAfter),
          _ => const PartnerLoginFailure(PartnerLoginFailureReason.unknown),
        },
    };
  }
}
