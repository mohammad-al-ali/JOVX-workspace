import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../../auth/data/api_member_auth_repository.dart';
import '../../auth/domain/member_auth_repository.dart';
import '../domain/offline_card.dart';
import 'offline_card_service.dart';

class CardCredential {
  final String? cardCode;
  final String? cardToken;

  const CardCredential._({this.cardCode, this.cardToken});

  factory CardCredential.fromJson(Map<String, dynamic> data) =>
      data['card_code'] != null
      ? CardCredential._(cardCode: data['card_code'].toString())
      : CardCredential._(cardToken: data['card_token'].toString());

  factory CardCredential.fromRaw(String rawValue) {
    final raw = rawValue.trim();
    if (raw.isEmpty) {
      throw JovxApiException('EMPTY_CARD_VALUE');
    }

    final extracted = _extractLegacyCode(raw);
    final legacy = RegExp(r'^JVXC-[A-Z0-9]{6,32}$').hasMatch(extracted);

    // IMPORTANT:
    // Secret physical-card tokens are case sensitive.
    // Never uppercase/normalize them. Only legacy JVXC public IDs are normalized.
    return legacy
        ? CardCredential._(cardCode: extracted)
        : CardCredential._(cardToken: raw);
  }

  Map<String, dynamic> get json =>
      cardCode != null ? {'card_code': cardCode} : {'card_token': cardToken};

  static String _extractLegacyCode(String raw) {
    String clean(dynamic value) =>
        value.toString().trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

    String fromMap(Map<dynamic, dynamic> obj) {
      const keys = [
        'card_code',
        'cardCode',
        'card',
        'barcode',
        'code',
        'card_public_id',
        'public_id',
      ];
      for (final key in keys) {
        final v = obj[key];
        if (v is String && v.trim().isNotEmpty) return clean(v);
      }
      return '';
    }

    if (raw.startsWith('{')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final result = fromMap(decoded);
          if (result.isNotEmpty) return result;
        }
      } catch (_) {}
    }

    try {
      final uri = Uri.parse(raw);
      const keys = ['card_code', 'cardCode', 'card', 'barcode', 'code', 'id'];
      for (final key in keys) {
        final v = uri.queryParameters[key];
        if (v != null && v.trim().isNotEmpty) return clean(v);
      }
      final decodedPath = Uri.decodeComponent(uri.path);
      final match = RegExp(
        r'(JVXC-[A-Z0-9_-]{4,80})',
        caseSensitive: false,
      ).firstMatch(decodedPath);
      if (match != null) return clean(match.group(1)!);
    } catch (_) {}

    final labelled = RegExp(
      r'(?:card[_ -]?code|card|barcode|code)\s*[:=|]\s*([A-Z0-9_-]{4,100})',
      caseSensitive: false,
    ).firstMatch(raw);
    if (labelled != null) return clean(labelled.group(1)!);

    final jovx = RegExp(
      r'(JVXC-[A-Z0-9_-]{4,80})',
      caseSensitive: false,
    ).firstMatch(raw);
    if (jovx != null) return clean(jovx.group(1)!);

    final simple = clean(raw);
    if (RegExp(r'^[A-Z0-9_-]{4,128}$').hasMatch(simple)) return simple;

    return '';
  }
}

class CardCheck {
  final CardCredential credential;
  final Map<String, dynamic> raw;
  final bool readyForActivation;
  final bool firstTime;
  final String memberNumber;
  final String fullName;
  final String planCode;

  const CardCheck({
    required this.credential,
    required this.raw,
    required this.readyForActivation,
    required this.firstTime,
    required this.memberNumber,
    required this.fullName,
    required this.planCode,
  });

  factory CardCheck.fromResponse(
    CardCredential credential,
    Map<String, dynamic> data,
  ) {
    final member = data['member'] is Map
        ? Map<String, dynamic>.from(data['member'] as Map)
        : <String, dynamic>{};

    final ready =
        data['card_state'] == 'ready' && data['needs_profile'] == true;
    final memberNumber = (member['member_number'] ?? '').toString();

    if (!ready && memberNumber.isEmpty) {
      throw JovxApiException('CARD_RESPONSE_INVALID', data: data);
    }

    return CardCheck(
      credential: credential,
      raw: data,
      readyForActivation: ready,
      firstTime: data['first_time'] == true,
      memberNumber: memberNumber,
      fullName: (member['full_name'] ?? '').toString(),
      planCode: (data['plan_code'] ?? 'platinum').toString(),
    );
  }
}

class ActivationDraft {
  final String fullName;
  final String phone;
  final bool existingAccount;

  const ActivationDraft({
    required this.fullName,
    required this.phone,
    required this.existingAccount,
  });
}

class CardAuthCompletion {
  final StoredSession? session;
  final String recoveryCode;
  final String memberNumber;

  const CardAuthCompletion({
    required this.session,
    required this.recoveryCode,
    this.memberNumber = '',
  });

  bool get hasRecoveryCode => recoveryCode.trim().isNotEmpty;

  factory CardAuthCompletion.fromResponse(
    Map<String, dynamic> data,
    StoredSession? Function(dynamic) sessionParser,
  ) {
    return CardAuthCompletion(
      session: sessionParser(data['session']),
      recoveryCode: (data['recovery_code'] ?? '').toString().trim(),
      memberNumber: data['member'] is Map
          ? (data['member']['member_number'] ?? '').toString()
          : '',
    );
  }
}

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

  /// Member sign-in on the Spring API. Null uses the app's default.
  final MemberAuthRepository? memberAuth;

  final spring.JovxApi? _springApi;

  /// Null where offline codes are not available (web, tests).
  final OfflineCardService? offlineCard;

  CardRepository({
    JovxApi? api,
    SessionStore? sessions,
    this.memberAuth,
    spring.JovxApi? springApi,
    this.offlineCard,
  }) : api = api ?? JovxApi(),
       sessions = sessions ?? SessionStore(),
       _springApi = springApi;

  Future<CardCheck> checkRaw(String raw) async {
    final value = raw.trim();
    final parsed = CardCredential.fromRaw(value);
    Future<CardCheck> check(CardCredential credential) async {
      final data = await api.function(
        JovxEndpoints.internalCardAuth,
        body: {'action': 'check', ...credential.json},
      );
      return CardCheck.fromResponse(credential, data);
    }

    // Registration hashes the original payload unless it is itself a public
    // JVXC code. A printed URL/JSON containing JVXC may therefore be physical.
    final direct = value.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (parsed.cardCode != null &&
        direct != parsed.cardCode &&
        value.length >= 4 &&
        value.length <= 512) {
      try {
        final physical = await check(CardCredential._(cardToken: value));
        if (physical.raw['unregistered'] != true) return physical;
        final legacy = await check(parsed);
        return legacy.raw['unregistered'] != true ? legacy : physical;
      } on JovxApiException catch (e) {
        if (e.status != 404 || e.code.toUpperCase() != 'UNKNOWN_CARD') rethrow;
      }
    }
    if (parsed.cardToken != null && value.length < 4) {
      throw JovxApiException('CARD_TOKEN_TOO_SHORT');
    }
    return check(parsed);
  }

  Future<ActivationDraft> prepareActivation({
    required CardCredential credential,
    required String fullName,
    required String phone,
  }) async {
    final data = await api.function(
      JovxEndpoints.internalCardAuth,
      body: {
        'action': 'prepare_activation',
        ...credential.json,
        'full_name': fullName,
        'phone': phone,
      },
    );

    if (data['account_exists'] == true && data['relink_available'] != true) {
      final code = (data['reason'] ?? 'existing_membership_unavailable')
          .toString();
      throw JovxApiException(code, data: data);
    }

    return ActivationDraft(
      fullName: fullName,
      phone: phone,
      existingAccount: data['account_exists'] == true,
    );
  }

  Future<CardAuthCompletion> setPin({
    required CardCredential credential,
    required String pin,
  }) async {
    final data = await api.function(
      JovxEndpoints.internalCardAuth,
      body: {'action': 'set_pin', ...credential.json, 'pin': pin},
    );
    return CardAuthCompletion.fromResponse(data, _optionalSession);
  }

  Future<CardAuthCompletion> activateNewCard({
    required CardCredential credential,
    required String fullName,
    required String phone,
    required String pin,
  }) async {
    final data = await api.function(
      JovxEndpoints.internalCardAuth,
      body: {
        'action': 'activate_new_card',
        ...credential.json,
        'full_name': fullName,
        'phone': phone,
        'pin': pin,
      },
    );
    return CardAuthCompletion.fromResponse(data, _optionalSession);
  }

  Future<StoredSession> loginExisting({
    required String memberNumber,
    required String pin,
  }) async {
    try {
      await (memberAuth ?? ApiMemberAuthRepository(sessions: sessions))
          .login(identifier: memberNumber, pin: pin);
    } on LoginFailure catch (failure) {
      throw JovxApiException(switch (failure.reason) {
        LoginFailureReason.invalidCredentials => 'invalid_credentials',
        LoginFailureReason.locked => 'account_locked',
        LoginFailureReason.rateLimited => 'too_many_attempts',
        LoginFailureReason.notAMember ||
        LoginFailureReason.familyAccount ||
        LoginFailureReason.notAFamilyAccount =>
          'MEMBER_ACCESS_NOT_ASSIGNED',
        LoginFailureReason.network => 'NETWORK_ERROR',
        LoginFailureReason.sessionChanged => 'SESSION_CHANGED',
        LoginFailureReason.unknown => 'LOGIN_FAILED',
      }, data: {
        if (failure.retryAfter != null)
          'retry_after_minutes': (failure.retryAfter!.inSeconds / 60).ceil(),
      });
    } on JovxApiException {
      rethrow;
    } on Object {
      // Anything else (storage, an unexpected client error) reaches the screen
      // as the same generic failure, never as a raw exception.
      throw JovxApiException('LOGIN_FAILED');
    }
    final session = sessions.currentMember;
    if (session == null) throw JovxApiException('SESSION_CHANGED');
    return session;
  }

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

  StoredSession? _optionalSession(dynamic value) {
    if (value is! Map) return null;
    final map = Map<String, dynamic>.from(value);
    if (map['access_token'] == null || map['refresh_token'] == null) {
      return null;
    }
    return StoredSession.fromJson(map);
  }
}
