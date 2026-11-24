import 'dart:convert';

import 'session_store.dart';

/// Cache identity only. JWT claims here are never used to authorize requests.
String? memberCacheIdentity(String accessToken) {
  try {
    final parts = accessToken.split('.');
    if (parts.length != 3) return null;
    final decoded = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (decoded is! Map) return null;
    final subject = (decoded['sub'] ?? '').toString().trim();
    final issuer = (decoded['iss'] ?? '').toString().trim();
    if (subject.isEmpty || issuer.isEmpty) return null;
    return jsonEncode([issuer, subject]);
  } catch (_) {
    return null;
  }
}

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
bool isSpringMemberSession(StoredSession session) =>
    session.accessToken.isNotEmpty && _springRefreshToken.hasMatch(session.refreshToken);
