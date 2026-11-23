import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';

/// Serializes every read/modify/write for an account, including cleanup.
/// The existing storage namespace is retained to preserve unresolved V2 keys.
class PointsRedemptionKeyStore {
  final FlutterSecureStorage storage;
  final String? Function() identityReader;
  static final Map<String, Future<void>> _queues = {};

  PointsRedemptionKeyStore({
    FlutterSecureStorage? storage,
    String? Function()? identityReader,
  }) : storage = storage ?? const FlutterSecureStorage(),
       identityReader = identityReader ?? (() => SessionManager.instance.memberIdentity);

  String requireIdentity() {
    final identity = identityReader();
    if (identity == null || identity.isEmpty) {
      throw JovxApiException('AUTH_REQUIRED');
    }
    return identity;
  }

  String _storageKey(String identity) =>
      'jovx.points.redemption.v2.${base64Url.encode(utf8.encode(identity))}';
  String _fingerprint(String productCode, int qty) =>
      '${productCode.trim().toLowerCase()}:$qty';
  bool _valid(String value) => RegExp(r'^[A-Za-z0-9._:-]{8,90}$').hasMatch(value);

  Future<T> _locked<T>(String identity, Future<T> Function() action) async {
    final previous = _queues[identity] ?? Future<void>.value();
    final done = Completer<void>();
    _queues[identity] = done.future;
    await previous;
    try {
      return await action();
    } finally {
      done.complete();
      if (identical(_queues[identity], done.future)) _queues.remove(identity);
    }
  }

  Future<Map<String, String>> _read(String identity) async {
    final raw = await storage.read(key: _storageKey(identity));
    if (raw == null) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded.entries.any((entry) =>
        entry.key is! String || entry.value is! String || !_valid(entry.value as String))) {
      throw const FormatException('Unresolved redemption record is corrupt');
    }
    return Map<String, String>.from(decoded);
  }

  Future<String> acquire({
    required String productCode,
    required int qty,
    String? identity,
  }) {
    final owner = identity ?? requireIdentity();
    return _locked(owner, () async {
      try {
        final attempts = await _read(owner);
        final fingerprint = _fingerprint(productCode, qty);
        final existing = attempts[fingerprint];
        if (existing != null) return existing;
        final random = Random.secure().nextInt(0x7fffffff).toRadixString(16);
        final created = 'POINTS-${DateTime.now().microsecondsSinceEpoch}-$random';
        attempts[fingerprint] = created;
        // No eviction: even an old key may represent a committed, unanswered request.
        await storage.write(key: _storageKey(owner), value: jsonEncode(attempts));
        return created;
      } catch (_) {
        throw JovxApiException('POINTS_IDEMPOTENCY_STORAGE_UNAVAILABLE');
      }
    });
  }

  Future<void> complete({
    required String productCode,
    required int qty,
    required String identity,
    required String requestKey,
  }) => _locked(identity, () async {
    try {
      final attempts = await _read(identity);
      final fingerprint = _fingerprint(productCode, qty);
      // A late response must never remove a newer attempt or another account's key.
      if (attempts[fingerprint] != requestKey) return;
      attempts.remove(fingerprint);
      // Write an empty object instead of deleting the record during cleanup.
      await storage.write(key: _storageKey(identity), value: jsonEncode(attempts));
    } catch (_) {
      throw JovxApiException('POINTS_IDEMPOTENCY_CLEANUP_PENDING');
    }
  });
}
