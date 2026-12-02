import 'package:dio/dio.dart' show DioException;
import 'package:flutter/foundation.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_providers.dart';
import '../../../core/storage/session_store.dart';
import '../domain/offline_card.dart';
import 'offline_card_store.dart';

/// What a call to the server left behind.
class OfflineSync {
  /// This phone is enrolled and the server just confirmed it.
  final bool confirmed;

  /// A server code saying the member may show no card code at all.
  final String? refusal;

  const OfflineSync._({this.confirmed = false, this.refusal});

  static const ready = OfflineSync._(confirmed: true);

  /// Nothing changed: no connection, a limit, or a server without the feature.
  static const unchanged = OfflineSync._();

  const OfflineSync.refused(String code) : this._(refusal: code);
}

/// Keeps this phone enrolled for offline card codes
/// (`PUT /member/offline-code/device` and `.../contact`) and makes the codes.
class OfflineCardService {
  static const _notEnrolled = 'OFFLINE_DEVICE_NOT_ENROLLED';
  static const _refusals = {
    'MEMBERSHIP_EXPIRED',
    'CARD_NOT_ACTIVE',
    'MEMBER_NOT_FOUND',
  };

  /// Contact is limited per hour, so a confirmation is reused for a while.
  static const _contactEvery = Duration(minutes: 1);

  final OfflineCardStore store;
  final DeviceClock clock;
  final Future<String?> Function() _owner;
  final spring.JovxApi? _api;

  Future<OfflineSync>? _running;
  DateTime? _confirmedAt;
  int _epoch = 0;

  OfflineCardService({
    this.store = const OfflineCardStore(),
    this.clock = const DeviceClock(),
    SessionStore? sessions,
    Future<String?> Function()? owner,
    spring.JovxApi? api,
  }) : _owner = owner ?? _signedInMember(sessions ?? SessionStore()),
       _api = api;

  /// Only Android keeps the secret out of backups the way the contract needs.
  static OfflineCardService? forThisDevice() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? OfflineCardService()
      : null;

  static Future<String?> Function() _signedInMember(SessionStore sessions) =>
      () async =>
          await sessions.readMember() == null ? null : sessions.memberIdentity;

  /// The code to show now, made on the phone. Null when this account is not
  /// enrolled or has to connect again.
  Future<OfflineCode?> code() async {
    try {
      final record = await _ownRecord();
      return record?.codeAt(await clock.read());
    } on Exception {
      return null;
    }
  }

  /// This account is enrolled, but its codes have run out.
  Future<bool> needsConnection() async {
    try {
      final record = await _ownRecord();
      return record != null && record.codeAt(await clock.read()) == null;
    } on Exception {
      return false;
    }
  }

  /// Renews the enrolment, enrolling first when needed. Runs one at a time and
  /// never throws. [force] contacts the server even if it just answered.
  Future<OfflineSync> sync({bool force = false}) =>
      _running ??= _sync(force).whenComplete(() => _running = null);

  /// Forgets the enrolment: sign-out, an ended sign-in, or a new one.
  Future<void> wipe() async {
    _epoch++;
    _confirmedAt = null;
    // A call still running belongs to the old sign-in; the next one starts over.
    _running = null;
    try {
      await store.clear();
    } on Exception {
      // The record names its owner, so another account never reads it.
    }
  }

  Future<OfflineCardRecord?> _ownRecord() async {
    final owner = await _owner();
    if (owner == null) return null;
    final record = await store.read();
    return record?.owner == owner ? record : null;
  }

  spring.OfflineCodeControllerClient get _client {
    final spring.JovxApi api = _api ?? appContainer.read(jovxApiProvider);
    return api.offlineCodeController;
  }

  Future<OfflineSync> _sync(bool force) async {
    final epoch = _epoch;
    try {
      final owner = await _owner();
      if (owner == null) return OfflineSync.unchanged;
      var record = await _ownRecord();

      if (record != null) {
        final last = _confirmedAt;
        if (!force &&
            last != null &&
            DateTime.now().difference(last) < _contactEvery) {
          return OfflineSync.ready;
        }
        try {
          return await _contact(record, epoch);
        } on DioException catch (error) {
          if (_code(error) != _notEnrolled) rethrow;
          await store.clear();
        }
      }

      // A slower retry can replace the new enrolment on the server before it
      // is confirmed; then it is made once more.
      for (var attempt = 0; attempt < 2; attempt++) {
        record = await _enrol(owner, epoch);
        if (record == null) return OfflineSync.unchanged;
        try {
          return await _contact(record, epoch);
        } on DioException catch (error) {
          if (_code(error) != _notEnrolled) {
            // Enrolled; only the confirmation did not arrive.
            return OfflineSync.ready;
          }
          await store.clear();
        }
      }
      return OfflineSync.unchanged;
    } on DioException catch (error) {
      final code = _code(error);
      if (_refusals.contains(code) && epoch == _epoch) {
        await wipe();
        return OfflineSync.refused(code);
      }
      return OfflineSync.unchanged;
    } on Exception {
      return OfflineSync.unchanged;
    }
  }

  Future<OfflineCardRecord?> _enrol(String owner, int epoch) async {
    final installation = await store.installationId();
    final answer = await _client.enrolOfflineDevice(
      body: spring.EnrolDeviceRequest(installationId: installation),
    );
    final received = await clock.read();
    final deviceId = answer.deviceId, secret = answer.secret;
    final step = answer.stepSeconds;
    final serverTime = answer.serverTime, expiresAt = answer.expiresAt;
    if (deviceId == null ||
        secret == null ||
        step == null ||
        serverTime == null ||
        expiresAt == null ||
        !OfflineCardRecord.isUsableDevice(deviceId, secret, step)) {
      return null;
    }
    // Signed out or switched while waiting: the answer is not kept.
    if (epoch != _epoch || await _owner() != owner) return null;
    final record = OfflineCardRecord(
      owner: owner,
      deviceId: deviceId,
      secret: secret,
      stepSeconds: step,
      serverTime: serverTime,
      expiresAt: expiresAt,
      answeredAt: received,
    );
    await store.write(record);
    return record;
  }

  Future<OfflineSync> _contact(OfflineCardRecord record, int epoch) async {
    final answer = await _client.reportOfflineDevice(
      body: spring.DeviceContactRequest(deviceId: record.deviceId),
    );
    final received = await clock.read();
    final serverTime = answer.serverTime, expiresAt = answer.expiresAt;
    if (serverTime == null || expiresAt == null) return OfflineSync.unchanged;
    if (epoch != _epoch || await _owner() != record.owner) {
      return OfflineSync.unchanged;
    }
    await store.write(
      OfflineCardRecord(
        owner: record.owner,
        deviceId: record.deviceId,
        secret: record.secret,
        stepSeconds: answer.stepSeconds ?? record.stepSeconds,
        serverTime: serverTime,
        expiresAt: expiresAt,
        answeredAt: received,
      ),
    );
    _confirmedAt = DateTime.now();
    return OfflineSync.ready;
  }

  static String _code(DioException error) =>
      spring.ApiFailure.from(error).code;
}
