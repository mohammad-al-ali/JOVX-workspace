import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/storage/member_session_identity.dart';
import '../../../core/storage/session_store.dart';

/// Drafts are private to the signed-in account, seller, and editing route.
/// They are never proof of a saved server operation.
class PartnerDraftStore {
  const PartnerDraftStore();
  static const _storage = FlutterSecureStorage();

  Future<String?> _key(SessionStore sessions, String scope) async {
    final session = await sessions.readPartner();
    if (session == null) return null;
    final identity = memberCacheIdentity(session.accessToken);
    if (identity == null) return null;
    return 'jovx_partner_draft_v1:${base64Url.encode(utf8.encode(identity))}:$scope';
  }

  Future<Map<String, dynamic>?> read(SessionStore sessions, String scope) async {
    final key = await _key(sessions, scope);
    if (key == null) return null;
    final raw = await _storage.read(key: key);
    if (raw == null) return null;
    final value = jsonDecode(raw);
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  Future<void> write(SessionStore sessions, String scope, Map<String, dynamic>? draft) async {
    final generation = sessions.partnerGeneration;
    final key = await _key(sessions, scope);
    if (generation != sessions.partnerGeneration) throw StateError('SESSION_CHANGED');
    if (key == null) return;
    if (draft == null) {
      await _storage.delete(key: key);
    } else {
      await _storage.write(key: key, value: jsonEncode(draft));
    }
  }
}
