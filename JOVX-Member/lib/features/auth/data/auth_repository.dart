import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';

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

  Future<RecoveryCodeResult> rotateRecoveryCode({
    required String currentPin,
  }) async {
    if (await sessions.readMember() == null) {
      throw JovxApiException('AUTH_REQUIRED');
    }
    return _issued(
      (client) => client.recoveryCodeController.rotateRecoveryCode(
        body: spring.RotateRecoveryCodeRequest(currentPin: currentPin),
      ),
    );
  }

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
      return 'رقم العضوية أو الهاتف أو رمز الاسترداد غير صحيح.';
    case 'pin_must_be_6_digits':
      return 'رمز PIN الجديد يجب أن يتكون من 6 أرقام.';
    case 'pin_too_weak':
      return 'اختر رمز PIN أقوى وتجنب 123456 والأرقام المتكررة.';
    case 'reset_failed':
      return 'تعذر تغيير رمز PIN حاليًا. حاول مرة أخرى.';
    case 'RATE_LIMITED':
    case 'ACCOUNT_LOCKED':
      return 'محاولات كثيرة جداً. حاول لاحقاً.';
    case 'RECOVERY_BUSY':
      return 'الخدمة مشغولة. أعد المحاولة بعد قليل.';
    case 'CURRENT_PIN_INCORRECT':
      return 'رمز PIN الحالي غير صحيح.';
    case 'ACCOUNT_UNAVAILABLE':
      return 'الحساب غير متاح حالياً.';
    case 'ROTATION_FAILED':
      return 'تعذر إنشاء رمز استرداد جديد.';
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
      return 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
    case 'RECOVERY_CODE_MISSING':
      return 'تمت العملية لكن لم يصل رمز الاسترداد من الخادم.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.';
    default:
      return 'تعذر إكمال عملية أمان الحساب حالياً.';
  }
}
