import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/offline_card.dart';

/// The enrolment in Keystore-backed secure storage. The app's Android backup
/// rules keep it, and the installation id, out of every backup and transfer.
class OfflineCardStore {
  static const _recordKey = 'jovx.offline_card.v1';
  static const _installationKey = 'jovx.offline_card.installation.v1';

  final FlutterSecureStorage storage;
  const OfflineCardStore({this.storage = const FlutterSecureStorage()});

  Future<OfflineCardRecord?> read() async {
    final raw = await storage.read(key: _recordKey);
    if (raw == null) return null;
    try {
      return OfflineCardRecord.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> write(OfflineCardRecord record) =>
      storage.write(key: _recordKey, value: jsonEncode(record.toJson()));

  Future<void> clear() => storage.delete(key: _recordKey);

  /// A random id made once per installation. It survives sign-out, so the
  /// server can tell the same phone coming back from a new one.
  Future<String> installationId() async {
    final existing = await storage.read(key: _installationKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = _randomUuid();
    await storage.write(key: _installationKey, value: created);
    return created;
  }

  static String _randomUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

/// The wall clock together with Android's elapsed-realtime clock.
class DeviceClock {
  static const _channel = MethodChannel('jovx/clock');

  const DeviceClock();

  Future<ClockReading> read() async {
    Map<String, Object?>? native;
    try {
      native = await _channel.invokeMapMethod<String, Object?>('read');
    } on Exception {
      // No native clock here: only the wall clock is used.
    }
    final boot = (native?['boot'] as num?)?.toInt();
    return ClockReading(
      wall: DateTime.now().toUtc(),
      elapsedMs: (native?['elapsed'] as num?)?.toInt(),
      bootCount: boot == null || boot < 0 ? null : boot,
    );
  }
}
