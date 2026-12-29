import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../../../core/localization/jovx_l10n.dart';

class RecoveryCodeResult {
  final String recoveryCode;

  const RecoveryCodeResult({
    required this.recoveryCode,
  });
}

class AuthRepository {
  final JovxApi api;
  final SessionStore sessions;

  final spring.JovxApi? _memberApi;

  AuthRepository({
    JovxApi? api,
    SessionStore? sessions,
    spring.JovxApi? memberApi,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        _memberApi = memberApi;

  // Member sign-in moved to the Spring API: see ApiMemberAuthRepository.

  /// Sets a new PIN with the member's recovery code. Called without a session.
  /// The code stays valid; the answer repeats it only for older app versions.
  Future<RecoveryCodeResult> resetPin({
    required String identifier,
    required String recoveryCode,
    required String newPin,
  }) =>
      _issued(
        (client) => client.recoveryCodeController.recoverPin(
          body: spring.RecoverPinRequest(username: identifier, recoveryCode: recoveryCode, newPin: newPin),
        ),
      );

  Future<RecoveryCodeResult> _issued(
    Future<spring.IssuedRecoveryCode> Function(spring.JovxApi client) request,
  ) async {
    final spring.JovxApi client = _memberApi ?? appContainer.read(jovxApiProvider);
    try {
      final issued = await request(client);
      return RecoveryCodeResult(recoveryCode: issued.recoveryCode);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  Future<Map<String, dynamic>> inspectCard(String code) =>
      api.function(
        JovxEndpoints.internalCardAuth,
        body: {
          'action': 'inspect',
          'card_code': code,
        },
      );

  Future<Map<String, dynamic>> memberActivate({
    required String activationCode,
    required String fullName,
    required String phone,
    required String pin,
  }) =>
      api.function(
        JovxEndpoints.internalMemberActivate,
        body: {
          'activation_code': activationCode,
          'full_name': fullName,
          'phone': phone,
          'pin': pin,
        },
      );
}

String pinRecoveryErrorText(JovxApiException error) {
  switch (error.code) {
    case 'INVALID_RECOVERY':
      return jovxL10n.pinRecoveryInvalidData;
    case 'pin_must_be_6_digits':
      return jovxL10n.pinRecoveryNewPinLength;
    case 'pin_too_weak':
      return jovxL10n.pinRecoveryWeakPin;
    case 'reset_failed':
      return jovxL10n.pinRecoveryChangeFailed;
    case 'RATE_LIMITED':
    case 'ACCOUNT_LOCKED':
      return jovxL10n.errorTooManyAttempts;
    case 'RECOVERY_BUSY':
      return jovxL10n.errorServiceBusy;
    case 'CURRENT_PIN_INCORRECT':
      return jovxL10n.errorCurrentPinWrong;
    case 'ACCOUNT_UNAVAILABLE':
      return jovxL10n.pinRecoveryAccountUnavailable;
    case 'ROTATION_FAILED':
      return jovxL10n.pinRecoveryCodeCreateFailed;
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
      return jovxL10n.sessionSignInExpired;
    case 'RECOVERY_CODE_MISSING':
      return jovxL10n.pinRecoveryCodeMissing;
    case 'NETWORK_TIMEOUT':
      return jovxL10n.errorSlowConnection;
    case 'NETWORK_ERROR':
      return jovxL10n.errorServerUnreachable;
    default:
      return jovxL10n.pinRecoverySecurityFailed;
  }
}
