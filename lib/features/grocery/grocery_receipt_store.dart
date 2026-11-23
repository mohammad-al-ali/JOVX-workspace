import 'dart:convert';
import 'dart:math';
import '../../core/storage/admin_session_store.dart';

/// Durable, account-scoped pending receipt. JWT sub is only a local namespace;
/// authorization remains entirely on the server.
class GroceryReceiptStore {
  GroceryReceiptStore(this.sessions);
  final AdminSessionStore sessions;
  String? _key;
  Future<String> key() async {
    if (_key != null) return _key!;
    final session = await sessions.read();
    if (session == null) throw StateError('AUTH_REQUIRED');
    final parts = session.accessToken.split('.');
    final claims =
        jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
            as Map;
    final user = claims['sub']?.toString() ?? '';
    if (user.isEmpty) throw StateError('AUTH_REQUIRED');
    return _key = 'jovx.admin.pending_receipt.v1.$user';
  }

  Future<Map<String, dynamic>?> read() async {
    final raw = await sessions.storage.read(key: await key());
    return raw == null
        ? null
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> write(Map<String, dynamic> value) async =>
      sessions.storage.write(key: await key(), value: jsonEncode(value));
  Future<void> clear() async => sessions.storage.delete(key: await key());
  static String newKey() {
    final random = Random.secure();
    return List.generate(
      24,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
