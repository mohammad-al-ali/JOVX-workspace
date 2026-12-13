import 'dart:convert';

import 'session_store.dart';

/// The unverified claims of a JWT access token, or null when it is not one.
Map<dynamic, dynamic>? _claims(String accessToken) {
  try {
    final parts = accessToken.split('.');
    if (parts.length != 3) return null;
    final decoded = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    return decoded is Map ? decoded : null;
  } catch (_) {
    return null;
  }
}

/// Cache identity only. JWT claims here are never used to authorize requests.
String? memberCacheIdentity(String accessToken) {
  final decoded = _claims(accessToken);
  if (decoded == null) return null;
  final subject = (decoded['sub'] ?? '').toString().trim();
  final issuer = (decoded['iss'] ?? '').toString().trim();
  if (subject.isEmpty || issuer.isEmpty) return null;
  return jsonEncode([issuer, subject]);
}

/// The account role of a family account's session on the Spring API.
const String familyMemberRole = 'FAMILY_MEMBER';

/// The role the Spring API wrote into the access token (its `role` claim), or
/// null when the token carries none.
///
/// Routing only: it chooses which routes and screens apply to the signed-in
/// account. It never authorizes anything; the server checks the role itself.
String? memberSessionRole(String accessToken) {
  final role = (_claims(accessToken)?['role'] ?? '').toString().trim();
  return role.isEmpty ? null : role;
}

/// Whether [session] belongs to a family account (role `FAMILY_MEMBER`)
/// rather than to a card holder.
bool isFamilyMemberSession(StoredSession? session) =>
    session != null && memberSessionRole(session.accessToken) == familyMemberRole;

/// The refresh tokens the Spring API issues: `r1.` + 32 random bytes in
/// unpadded base64url. Mirrors `TokenSupport.validRefresh` in the backend's
/// security module; keep the two in step.
final RegExp _springRefreshToken = RegExp(r'^r1\.[A-Za-z0-9_-]{43}$');

/// Whether a stored member session was issued by the Spring API.
///
/// Routing only, never authorization: member flows that are not migrated yet
/// obtain a Supabase session, and those tokens must never be stored as the
/// member session or sent to the Spring server. Positive identification: only a
/// session whose refresh token has the Spring shape qualifies; everything else
/// (a Supabase JWT or opaque token, an empty value) does not.
bool isSpringMemberSession(StoredSession session) => isSpringSession(session);

/// Whether [session] was issued by the Spring API (any role): its refresh token has the
/// Spring shape. The partner slot uses the same test, so a Spring partner session is never
/// sent to Supabase and a Supabase one is never sent to Spring.
bool isSpringSession(StoredSession session) =>
    session.accessToken.isNotEmpty && _springRefreshToken.hasMatch(session.refreshToken);
