import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../domain/auth_models.dart';

class AuthResult {
  final StoredSession session;
  final MemberHint member;

  const AuthResult(this.session, this.member);
}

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

  Future<AuthResult> familyLogin({
    required String phone,
    required String pin,
  }) async {
    final data = await api.function(
      JovxEndpoints.familyMemberLogin,
      body: {
        'phone': phone,
        'pin': pin,
      },
    );

    return AuthResult(
      _session(data['session']),
      MemberHint.fromJson(
        data['member'] as Map<String, dynamic>?,
      ),
    );
  }

  Future<AuthResult> familyActivateAndLogin({
    required String activationCode,
    String fullName = '',
    void Function()? onActivated,
    required String phone,
    required String pin,
  }) async {
    await api.function(
      JovxEndpoints.familyMemberActivate,
      body: {
        'activation_code': activationCode,
        'full_name': fullName,
        'phone': phone,
        'pin': pin,
      },
    );

    onActivated?.call();
    return familyLogin(
      phone: phone,
      pin: pin,
    );
  }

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

  StoredSession _session(dynamic value) {
    if (value is! Map) {
      throw JovxApiException('SESSION_MISSING');
    }

    final map = Map<String, dynamic>.from(value);

    if (map['access_token'] == null ||
        map['refresh_token'] == null) {
      throw JovxApiException('SESSION_MISSING');
    }

    return StoredSession.fromJson(map);
  }
}

String familyAccessErrorText(JovxApiException error) {
  final retryMinutes =
      (error.data['retry_after_minutes'] as num?)?.toInt();

  switch (error.code) {
    case 'FAMILY_INVITE_NAME_REQUIRED':
      return 'اطلب من صاحب العضوية إعادة الدعوة مع الاسم الكامل.';
    case 'invalid_credentials':
      return 'رقم الهاتف أو PIN غير صحيح.';
    case 'too_many_attempts':
      return retryMinutes == null
          ? 'محاولات كثيرة جداً. حاول لاحقاً.'
          : 'محاولات كثيرة جداً. حاول بعد $retryMinutes دقيقة.';
    case 'account_locked':
      return retryMinutes == null
          ? 'تم قفل الحساب مؤقتاً.'
          : 'تم قفل الحساب مؤقتاً لمدة $retryMinutes دقيقة.';
    case 'account_unavailable':
      return 'هذا الحساب غير متاح حالياً.';
    case 'FAMILY_MEMBERSHIP_INACTIVE':
      return 'عضوية فرد العائلة غير فعالة أو انتهت.';
    case 'INVALID_ACTIVATION_DATA':
      return 'تحقق من كود الدعوة والاسم والهاتف وPIN.';
    case 'PIN_TOO_WEAK':
      return 'اختر PIN أقوى وتجنب الأرقام المتكررة أو المتسلسلة.';
    case 'ACTIVATION_CODE_INVALID':
      return 'كود دعوة العائلة غير صحيح أو تم استخدامه.';
    case 'ACTIVATION_CODE_EXPIRED':
      return 'انتهت صلاحية كود الدعوة. اطلب دعوة جديدة من صاحب العضوية.';
    case 'ACTIVATION_PHONE_MISMATCH':
      return 'رقم الهاتف لا يطابق الرقم الموجود في الدعوة.';
    case 'PHONE_ALREADY_REGISTERED':
      return 'رقم الهاتف مسجل مسبقاً في JOVX.';
    case 'PRIMARY_MEMBERSHIP_NOT_ACTIVE':
      return 'العضوية الأساسية للعائلة غير فعالة حالياً.';
    case 'FAMILY_INVITE_NOT_ACTIVE':
      return 'دعوة العائلة لم تعد فعالة.';
    case 'ACCOUNT_CREATE_FAILED':
    case 'FAMILY_ACTIVATION_FAILED':
      return 'تعذر تفعيل حساب فرد العائلة حالياً.';
    case 'SESSION_MISSING':
      return 'تم التحقق لكن تعذر إنشاء جلسة الدخول.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.';
    default:
      return 'تعذر إكمال دخول فرد العائلة حالياً.';
  }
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
