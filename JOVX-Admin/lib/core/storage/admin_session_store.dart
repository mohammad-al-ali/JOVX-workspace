import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminSession {
  final String accessToken;
  final String refreshToken;
  final int? expiresAt;
  final String tokenType;

  const AdminSession({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.tokenType,
  });

  factory AdminSession.fromJson(Map<String, dynamic> json) {
    return AdminSession(
      accessToken: (json['access_token'] ?? '').toString(),
      refreshToken: (json['refresh_token'] ?? '').toString(),
      expiresAt: json['expires_at'] is num
          ? (json['expires_at'] as num).toInt()
          : int.tryParse((json['expires_at'] ?? '').toString()),
      tokenType: (json['token_type'] ?? 'bearer').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'expires_at': expiresAt,
        'token_type': tokenType,
      };

  bool get isValid => accessToken.isNotEmpty && refreshToken.isNotEmpty;

  bool get expiringSoon {
    if (expiresAt == null) return false;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return expiresAt! <= now + 90;
  }
}

class AdminSessionStore {
  static const _key = 'jovx.admin.session.v1';
  static AdminSession? _memory;
  static bool _hydrated = false;
  static Future<AdminSession?>? _readInFlight;
  static int _revision = 0;
  static Future<void> _writes = Future<void>.value();

  Future<void> _persist(Future<void> Function() action) {
    final next = _writes.then((_) => action());
    _writes = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }

  bool isCurrent(AdminSession session) => identical(_memory, session);

  Future<bool> replaceIfCurrent(AdminSession expected, AdminSession replacement) async {
    if (!isCurrent(expected)) return false;
    await write(replacement);
    return isCurrent(replacement);
  }

  Future<void> clearIfCurrent(AdminSession expected) async {
    if (isCurrent(expected)) await clear();
  }

  final FlutterSecureStorage storage;

  AdminSessionStore({FlutterSecureStorage? storage})
      : storage = storage ?? const FlutterSecureStorage();

  AdminSession? get current => _memory;

  Future<AdminSession?> read() {
    if (_hydrated) return Future<AdminSession?>.value(_memory);
    final running = _readInFlight;
    if (running != null) return running;

    final future = _readSecure();
    _readInFlight = future;
    return future.whenComplete(() {
      if (identical(_readInFlight, future)) _readInFlight = null;
    });
  }

  Future<AdminSession?> _readSecure() async {
    final revision = _revision;
    final raw = await storage.read(key: _key);
    if (revision != _revision) return _memory;
    AdminSession? session;
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw);
        if (data is Map) {
          final parsed = AdminSession.fromJson(Map<String, dynamic>.from(data));
          if (parsed.isValid) session = parsed;
        }
      } catch (_) {}
    }
    _memory = session;
    _hydrated = true;
    return session;
  }

  Future<void> write(AdminSession session) async {
    // Publish the fresh session to RAM before the durable platform-channel write.
    // All API calls in this process can immediately reuse it without reopening
    // Android Keystore / Secure Storage on every request.
    _revision++;
    _memory = session;
    _hydrated = true;
    await _persist(() => storage.write(key: _key, value: jsonEncode(session.toJson())));
  }

  Future<void> clear() async {
    _revision++;
    _memory = null;
    _hydrated = true;
    await _persist(() => storage.delete(key: _key));
  }
}
