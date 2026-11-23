import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../domain/savings_models.dart';

class SavingsRepository {
  final JovxApi api;
  final SessionStore sessions;

  SavingsRepository({JovxApi? api, SessionStore? sessions})
      : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore();

  Future<SavingsSnapshot> load() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');

    final data = await api.function(
      JovxEndpoints.memberSavings,
      method: 'GET',
      session: session,
    );
    return SavingsSnapshot.fromJson(data);
  }
}

String savingsErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
    case 'MEMBERSHIP_NOT_FOUND':
      return 'لا توجد عضوية مرتبطة بهذا الحساب.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول التحديث مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.';
    case 'SAVINGS_LOAD_FAILED':
      return 'تعذر تحميل سجل التوفير حالياً.';
    default:
      return 'تعذر تحميل التوفير والعمليات.';
  }
}
