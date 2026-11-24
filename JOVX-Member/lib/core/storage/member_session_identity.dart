import 'dart:convert';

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
