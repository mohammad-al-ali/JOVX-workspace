import 'dart:convert';

import '../config/jovx_config.dart';

Map<dynamic, dynamic>? _jwtPayload(String token) {
  try {
    final parts = token.split('.');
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
  final payload = _jwtPayload(accessToken);
  if (payload == null) return null;
  final subject = (payload['sub'] ?? '').toString().trim();
  final issuer = (payload['iss'] ?? '').toString().trim();
  if (subject.isEmpty || issuer.isEmpty) return null;
  return jsonEncode([issuer, subject]);
}

/// Whether a stored member access token belongs to the Spring API.
///
/// Routing only, never authorization (the signature is not checked): member
/// flows that are not migrated yet still store a Supabase session under the
/// same key, and those tokens must never be sent to the Spring server. A token
/// is Spring-issued unless its `iss` names the Supabase project.
bool isSpringMemberToken(String accessToken, {String supabaseUrl = JovxConfig.supabaseUrl}) {
  final issuer = (_jwtPayload(accessToken)?['iss'] ?? '').toString().trim().toLowerCase();
  if (issuer.isEmpty) return true;
  var host = Uri.tryParse(issuer)?.host ?? '';
  // An issuer written without a scheme ("project.supabase.co/auth/v1").
  if (host.isEmpty) host = Uri.tryParse('https://$issuer')?.host ?? '';
  final supabaseHost = (Uri.tryParse(supabaseUrl)?.host ?? '').toLowerCase();
  final supabase = (supabaseHost.isNotEmpty && host == supabaseHost) ||
      host == 'supabase.co' ||
      host.endsWith('.supabase.co');
  return !supabase;
}
