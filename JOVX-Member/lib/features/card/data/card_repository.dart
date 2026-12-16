import 'dart:async';

import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../domain/offline_card.dart';
import 'offline_card_service.dart';

class MemberScanToken {
  final String token;
  final DateTime? expiresAt;
  final int expiresInSeconds;

  /// Made on this phone, so a new one is available the moment it runs out.
  final bool offline;

  const MemberScanToken({
    required this.token,
    required this.expiresAt,
    required this.expiresInSeconds,
    this.offline = false,
  });

  factory MemberScanToken.fromOffline(OfflineCode code, {DateTime? now}) =>
      MemberScanToken(
        token: code.value,
        expiresAt: (now ?? DateTime.now()).add(code.validFor),
        expiresInSeconds: code.validFor.inSeconds,
        offline: true,
      );

  factory MemberScanToken.fromJson(Map<String, dynamic> data) {
    final token = (data['scan_token'] ?? '').toString().trim();
    if (token.isEmpty) {
      throw JovxApiException('SCAN_TOKEN_MISSING', data: data);
    }

    return MemberScanToken(
      token: token,
      expiresAt:
          DateTime.tryParse((data['expires_at'] ?? '').toString())?.toLocal() ??
          DateTime.now().add(
            Duration(
              seconds: ((data['expires_in'] as num?)?.toInt() ?? 60)
                  .clamp(0, 3600)
                  .toInt(),
            ),
          ),
      expiresInSeconds: (data['expires_in'] as num?)?.toInt() ?? 60,
    );
  }

  /// The code as the Spring API returns it. Without an expiry time it is
  /// treated as valid for one minute.
  factory MemberScanToken.fromApi(spring.ScanToken data, {DateTime? now}) {
    final token = (data.token ?? '').trim();
    if (token.isEmpty) throw JovxApiException('SCAN_TOKEN_MISSING');
    final received = now ?? DateTime.now();
    final expiry =
        data.expiresAt?.toLocal() ?? received.add(const Duration(seconds: 60));
    return MemberScanToken(
      token: token,
      expiresAt: expiry,
      expiresInSeconds: expiry.difference(received).inSeconds.clamp(0, 3600),
    );
  }

  int remainingSeconds([DateTime? now]) {
    final expiry = expiresAt;
    if (expiry == null) return expiresInSeconds;
    final remaining = expiry.difference(now ?? DateTime.now());
    if (remaining.isNegative) return 0;
    return remaining.inSeconds + 1;
  }

  bool get expired => remainingSeconds() <= 0;
}

class CardRepository {
  final JovxApi api;
  final SessionStore sessions;

  final spring.JovxApi? _springApi;

  /// Null where offline codes are not available (web, tests).
  final OfflineCardService? offlineCard;

  CardRepository({
    JovxApi? api,
    SessionStore? sessions,
    spring.JovxApi? springApi,
    this.offlineCard,
  }) : api = api ?? JovxApi(),
       sessions = sessions ?? SessionStore(),
       _springApi = springApi;

  /// The code to show. An enrolled phone makes it itself, with or without a
  /// connection; otherwise it is the short-lived one from the Spring API
  /// (`POST /member/scan-token`).
  Future<MemberScanToken> scanToken() async {
    if (await sessions.readMember() == null) {
      throw JovxApiException('AUTH_REQUIRED');
    }
    final offline = offlineCard;
    if (offline != null) {
      var code = await offline.code();
      if (code != null) {
        // Renews the enrolment without keeping the member waiting.
        unawaited(offline.sync());
        return MemberScanToken.fromOffline(code);
      }
      final outcome = await offline.sync(force: true);
      final refusal = outcome.refusal;
      if (refusal != null) throw JovxApiException(refusal);
      code = await offline.code();
      if (code != null) return MemberScanToken.fromOffline(code);
    }
    final spring.JovxApi client =
        _springApi ?? appContainer.read(jovxApiProvider);
    try {
      return MemberScanToken.fromApi(await client.memberController.scanToken());
    } on DioException catch (error) {
      final failure = legacyApiException(error);
      const unreachable = {'NETWORK_ERROR', 'NETWORK_TIMEOUT'};
      if (offline != null &&
          unreachable.contains(failure.code) &&
          await offline.needsConnection()) {
        throw JovxApiException('OFFLINE_CODE_EXPIRED');
      }
      throw failure;
    }
  }
}
