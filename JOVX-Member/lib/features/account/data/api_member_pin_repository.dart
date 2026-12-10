import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/member_pin_repository.dart';

/// [MemberPinRepository] on the Spring API: `PUT /api/v1/account/pin` and the
/// public `POST /api/v1/auth/pin-reset`.
final class ApiMemberPinRepository implements MemberPinRepository {
  ApiMemberPinRepository({spring.JovxApi? api}) : _api = api;

  final spring.JovxApi? _api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<void> changePin({required String currentPin, required String newPin}) => _call(
        () => _client.accountController.changePin(
          body: spring.PinChange(currentPin: currentPin, newPin: newPin),
        ),
      );

  @override
  Future<void> resetWithRecoveryCode({
    required String identifier,
    required String recoveryCode,
    required String newPin,
  }) =>
      // The answer repeats the code for older app versions; nothing here reads or keeps it.
      _call(
        () => _client.recoveryCodeController.recoverPin(
          body: spring.RecoverPinRequest(
            username: identifier.trim(),
            recoveryCode: recoveryCode.trim(),
            newPin: newPin,
          ),
        ),
      );

  Future<void> _call(Future<Object?> Function() request) async {
    try {
      await request();
    } on DioException catch (error) {
      throw PinChangeException(_reason(legacyApiException(error).code));
    }
  }

  static PinChangeFailure _reason(String code) => switch (code) {
        'CURRENT_PIN_INCORRECT' => PinChangeFailure.currentPinIncorrect,
        'PIN_UNCHANGED' => PinChangeFailure.pinUnchanged,
        'INVALID_PIN' || 'INVALID_REQUEST' => PinChangeFailure.invalidPin,
        'INVALID_RECOVERY' => PinChangeFailure.invalidRecovery,
        'ACCOUNT_LOCKED' => PinChangeFailure.locked,
        'RATE_LIMITED' => PinChangeFailure.rateLimited,
        'RECOVERY_BUSY' => PinChangeFailure.busy,
        'AUTH_REQUIRED' || 'INVALID_CREDENTIALS' || 'FORBIDDEN' => PinChangeFailure.sessionEnded,
        'NETWORK_ERROR' || 'NETWORK_TIMEOUT' => PinChangeFailure.network,
        _ => PinChangeFailure.unknown,
      };
}
