import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../../core/storage/admin_session_store.dart';
import '../../../data/admin_repository.dart';

/// Why a sign-in failed; the login screen turns it into words.
enum AdminSignInFailureReason {
  invalidCredentials,
  notStaff,
  locked,
  rateLimited,
  network,
  unknown,
}

final class AdminSignInFailure implements Exception {
  final AdminSignInFailureReason reason;
  const AdminSignInFailure(this.reason);
}

/// Staff sign-in. The session lives on the Spring server; the legacy
/// Supabase session is no longer created (owner decision 2026-12-04), so the
/// screens that still call `admin-*` functions fail until they migrate.
abstract interface class AdminAuthRepository {
  /// The signed-in staff member, or null when there is no usable session.
  /// Throws [ApiFailure] when the server cannot be reached.
  Future<AdminIdentity?> restore();

  Future<AdminIdentity> signIn({required String username, required String pin});

  Future<void> signOut();

  /// The session's authorities (`GET /session`), read again. Throws when the
  /// server cannot be reached or answers an error.
  Future<Set<String>> authorities();
}

/// Roles the server lets into administration (`AdministrationLoginPolicy`).
const _staffRoles = {'SUPER_ADMIN', 'ADMIN'};

final class ApiAdminAuthRepository implements AdminAuthRepository {
  ApiAdminAuthRepository({
    required this.api,
    required this.tokens,
    AdminSessionStore? legacy,
  }) : _legacy = legacy ?? AdminSessionStore();

  final JovxApi api;
  final TokenStore tokens;
  final AdminSessionStore _legacy;

  @override
  Future<AdminIdentity?> restore() async {
    if (await tokens.read() == null) {
      await _dropLegacy();
      return null;
    }
    final SessionView view;
    try {
      view = await api.sessionController.session();
    } on DioException catch (error) {
      // The shared interceptor already refreshed on 401 and cleared the tokens only if the
      // server refused the refresh token. Tokens still stored mean the refresh could not
      // complete (no network, 5xx, 429) or a proxy answered: keep the session, let the
      // caller offer a retry.
      if (await tokens.read() == null) {
        await _dropLegacy();
        return null;
      }
      throw ApiFailure.from(error);
    }
    final role = _role(view.authorities ?? const []);
    final id = view.subject ?? '';
    if (role == null || id.isEmpty) {
      await signOut();
      return null;
    }
    return AdminIdentity(
      role: role.toLowerCase(),
      userId: id,
      authorities: (view.authorities ?? const <String>[]).toSet(),
    );
  }

  @override
  Future<AdminIdentity> signIn({
    required String username,
    required String pin,
  }) async {
    final LoginResult result;
    try {
      result = await api.authController.login(
        body: Login(username: username, password: pin),
      );
    } on DioException catch (error) {
      throw _failure(ApiFailure.from(error));
    }
    final access = result.session?.accessToken ?? '';
    final refresh = result.session?.refreshToken ?? '';
    final role = result.account?.role ?? '';
    final id = result.account?.id ?? '';
    if (access.isEmpty || refresh.isEmpty || id.isEmpty) {
      throw const AdminSignInFailure(AdminSignInFailureReason.unknown);
    }
    // A member, partner or courier account never becomes an admin session.
    if (!_staffRoles.contains(role)) {
      await _revoke(refresh);
      throw const AdminSignInFailure(AdminSignInFailureReason.notStaff);
    }
    await tokens.write(AuthTokens(accessToken: access, refreshToken: refresh));
    await _dropLegacy();
    return AdminIdentity(
      role: role.toLowerCase(),
      userId: id,
      username: username,
      authorities: await _authoritiesOrNull(),
    );
  }

  @override
  Future<void> signOut() async {
    try {
      final current = await tokens.read();
      if (current != null) await _revoke(current.refreshToken);
    } finally {
      await tokens.clear();
      await _dropLegacy();
    }
  }

  @override
  Future<Set<String>> authorities() async {
    try {
      final view = await api.sessionController.session();
      return (view.authorities ?? const <String>[]).toSet();
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
  }

  /// The authorities at sign-in, or null when they cannot be read now (the
  /// points store tab then offers a retry).
  Future<Set<String>?> _authoritiesOrNull() async {
    try {
      return await authorities();
    } on Object {
      return null;
    }
  }

  static String? _role(List<String> authorities) {
    for (final authority in authorities) {
      if (!authority.startsWith('ROLE_')) continue;
      final role = authority.substring(5);
      if (_staffRoles.contains(role)) return role;
    }
    return null;
  }

  Future<void> _revoke(String refreshToken) async {
    try {
      await api.authController.logout(
        body: Refresh(refreshToken: refreshToken),
      );
    } on Object {
      // Best effort: the server session ends at its own deadline.
    }
  }

  /// An older app version may have left a Supabase session on the device; it
  /// belongs to whoever signed in then, so it never outlives this sign-in.
  Future<void> _dropLegacy() async {
    try {
      final old = await _legacy.read();
      if (old != null) await _legacy.clearIfCurrent(old);
    } on Object {
      // Nothing stored, or the keystore is unavailable.
    }
  }

  static AdminSignInFailure _failure(ApiFailure failure) {
    if (failure.isNetwork) {
      return const AdminSignInFailure(AdminSignInFailureReason.network);
    }
    return AdminSignInFailure(switch (failure.code) {
      'INVALID_CREDENTIALS' ||
      'INVALID_REQUEST' => AdminSignInFailureReason.invalidCredentials,
      'ACCOUNT_LOCKED' => AdminSignInFailureReason.locked,
      'RATE_LIMITED' => AdminSignInFailureReason.rateLimited,
      _ => switch (failure.status) {
        401 => AdminSignInFailureReason.invalidCredentials,
        423 => AdminSignInFailureReason.locked,
        429 => AdminSignInFailureReason.rateLimited,
        _ => AdminSignInFailureReason.unknown,
      },
    });
  }
}
