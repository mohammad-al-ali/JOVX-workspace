import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// The card code the phone makes itself (`JX3.`), so it works without a
/// connection. Format and rules: the backend's offline card code contract.
const offlineCodePrefix = 'JX3.';

/// The code for one time [step]: the device id, the step, and the first 16
/// bytes of an HMAC-SHA256 over both, in unpadded base64url.
String offlineCardCode(List<int> secret, String deviceId, int step) {
  final body = Uint8List(12)
    ..setRange(0, 8, [
      for (var i = 0; i < 16; i += 2)
        int.parse(deviceId.substring(i, i + 2), radix: 16),
    ]);
  ByteData.sublistView(body).setUint32(8, step);
  final mac = Hmac(
    sha256,
    secret,
  ).convert([...ascii.encode(offlineCodePrefix), ...body]).bytes;
  final bytes = [...body, ...mac.take(16)];
  return '$offlineCodePrefix${base64Url.encode(bytes).replaceAll('=', '')}';
}

/// What the device's clocks said at one moment.
class ClockReading {
  /// The wall clock, which the user can change.
  final DateTime wall;

  /// Milliseconds since the device booted, sleep included. Null when the
  /// platform does not tell.
  final int? elapsedMs;

  /// Which boot [elapsedMs] belongs to. Null when the platform does not tell.
  final int? bootCount;

  const ClockReading({required this.wall, this.elapsedMs, this.bootCount});
}

/// A code ready to show, and how long it stays the current one.
class OfflineCode {
  final String value;
  final Duration validFor;
  const OfflineCode(this.value, this.validFor);
}

/// This phone's enrolment, as the server last confirmed it.
class OfflineCardRecord {
  /// The account it belongs to; another account never reads it.
  final String owner;
  final String deviceId;

  /// 32 bytes in unpadded base64url. Never logged, never leaves the device.
  final String secret;
  final int stepSeconds;

  /// The server's clock at its last answer, and when its codes stop counting.
  final DateTime serverTime, expiresAt;

  /// This device's clocks when that answer arrived.
  final ClockReading answeredAt;

  /// A wall clock that went back further than this cannot be trusted.
  static const _tolerance = Duration(minutes: 2);

  const OfflineCardRecord({
    required this.owner,
    required this.deviceId,
    required this.secret,
    required this.stepSeconds,
    required this.serverTime,
    required this.expiresAt,
    required this.answeredAt,
  });

  /// The server's time as it should be [now]. Within the same boot it follows
  /// the monotonic clock, so changing the wall clock has no effect; after a
  /// restart only the wall clock can tell how long has passed. Null when that
  /// is clearly wrong.
  DateTime? serverNow(ClockReading now) {
    final then = answeredAt;
    final sameBoot =
        then.elapsedMs != null &&
        now.elapsedMs != null &&
        then.bootCount != null &&
        then.bootCount == now.bootCount &&
        now.elapsedMs! >= then.elapsedMs!;
    final passed = sameBoot
        ? Duration(milliseconds: now.elapsedMs! - then.elapsedMs!)
        : now.wall.difference(then.wall);
    if (passed < -_tolerance) return null;
    return serverTime.add(passed);
  }

  /// The current code, or null once the phone has to connect again.
  OfflineCode? codeAt(ClockReading now) {
    final time = serverNow(now);
    if (time == null || !time.isBefore(expiresAt)) return null;
    final stepMs = stepSeconds * 1000;
    final ms = time.millisecondsSinceEpoch;
    final step = ms ~/ stepMs;
    return OfflineCode(
      offlineCardCode(
        base64Url.decode(base64Url.normalize(secret)),
        deviceId,
        step,
      ),
      Duration(milliseconds: (step + 1) * stepMs - ms),
    );
  }

  Map<String, Object?> toJson() => {
    'owner': owner,
    'deviceId': deviceId,
    'secret': secret,
    'stepSeconds': stepSeconds,
    'serverTime': serverTime.toUtc().toIso8601String(),
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'wall': answeredAt.wall.toUtc().toIso8601String(),
    'elapsedMs': answeredAt.elapsedMs,
    'bootCount': answeredAt.bootCount,
  };

  /// Null for anything that is not a complete, usable record.
  static OfflineCardRecord? fromJson(Object? json) {
    if (json is! Map) return null;
    final owner = json['owner'], deviceId = json['deviceId'];
    final secret = json['secret'], step = json['stepSeconds'];
    final serverTime = DateTime.tryParse('${json['serverTime']}');
    final expiresAt = DateTime.tryParse('${json['expiresAt']}');
    final wall = DateTime.tryParse('${json['wall']}');
    if (owner is! String ||
        deviceId is! String ||
        secret is! String ||
        step is! int ||
        serverTime == null ||
        expiresAt == null ||
        wall == null ||
        !isUsableDevice(deviceId, secret, step)) {
      return null;
    }
    return OfflineCardRecord(
      owner: owner,
      deviceId: deviceId,
      secret: secret,
      stepSeconds: step,
      serverTime: serverTime,
      expiresAt: expiresAt,
      answeredAt: ClockReading(
        wall: wall,
        elapsedMs: json['elapsedMs'] as int?,
        bootCount: json['bootCount'] as int?,
      ),
    );
  }

  static bool isUsableDevice(String deviceId, String secret, int stepSeconds) {
    if (stepSeconds <= 0 || !RegExp(r'^[0-9a-f]{16}$').hasMatch(deviceId)) {
      return false;
    }
    try {
      return base64Url.decode(base64Url.normalize(secret)).length == 32;
    } on FormatException {
      return false;
    }
  }
}
