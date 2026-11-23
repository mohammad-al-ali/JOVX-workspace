import '../../../core/config/jovx_config.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../domain/account_models.dart';

class AccountRepository {
  final JovxApi api;
  final SessionStore sessions;

  AccountRepository({
    JovxApi? api,
    SessionStore? sessions,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore();

  Future<AccountDetails> loadDetails() async {
    final session = await _memberSession();
    final data = await api.function(
      JovxEndpoints.memberMe,
      method: 'GET',
      session: session,
      query: const {'mode': 'account'},
    );
    return AccountDetails.fromJson(data);
  }

  Future<AccountDeletionRequest?> deletionStatus() async {
    final session = await _memberSession();
    final data = await api.function(
      JovxEndpoints.memberAccountDeletion,
      method: 'GET',
      session: session,
    );
    final raw = data['request'];
    if (raw is! Map) return null;
    return AccountDeletionRequest.fromJson(
      Map<String, dynamic>.from(raw),
    );
  }

  Future<AccountDeletionRequest> requestDeletion() async {
    final session = await _memberSession();
    final data = await api.function(
      JovxEndpoints.memberAccountDeletion,
      session: session,
      body: const {
        'action': 'request',
        'source': 'app',
      },
    );
    final raw = data['request'];
    if (raw is! Map) {
      throw JovxApiException('DELETION_REQUEST_INVALID');
    }
    return AccountDeletionRequest.fromJson(
      Map<String, dynamic>.from(raw),
    );
  }

  Future<void> cancelDeletion() async {
    final session = await _memberSession();
    await api.function(
      JovxEndpoints.memberAccountDeletion,
      session: session,
      body: const {'action': 'cancel'},
    );
  }

  Uri legalUri(String page) {
    return Uri.parse(
      '${JovxConfig.supabaseUrl}/functions/v1/${JovxEndpoints.legal}',
    ).replace(queryParameters: {'page': page});
  }

  Future<StoredSession> _memberSession() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }
}

String accountErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.';
    case 'DELETION_STATUS_FAILED':
      return 'تعذر تحميل حالة طلب حذف الحساب.';
    case 'DELETION_REQUEST_CREATE_FAILED':
      return 'تعذر إنشاء طلب الحذف. حاول مجدداً.';
    case 'DELETION_REQUEST_NOT_FOUND':
      return 'لا يوجد طلب حذف مفتوح.';
    case 'DELETION_REQUEST_NOT_CANCELLABLE':
      return 'بدأت معالجة الطلب ولم يعد قابلاً للإلغاء من التطبيق.';
    case 'DELETION_CANCEL_FAILED':
      return 'تعذر إلغاء طلب الحذف.';
    default:
      return 'تعذر إكمال العملية حالياً.';
  }
}
