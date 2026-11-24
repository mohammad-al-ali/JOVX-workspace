import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../domain/support_models.dart';

class SupportRepository {
  final JovxApi api;
  final SessionStore sessions;

  SupportRepository({JovxApi? api, SessionStore? sessions})
      : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore();

  Future<List<SupportTicketSummary>> list() async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.supportMember,
      method: 'GET',
      session: session,
    );

    return (data['rows'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => SupportTicketSummary.fromJson(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList();
  }

  Future<SupportTicketDetails> ticket(String id) async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.supportMember,
      method: 'GET',
      session: session,
      query: {'ticket_id': id},
    );
    return SupportTicketDetails.fromJson(data);
  }

  Future<SupportCreateResult> create({
    required String subject,
    required String body,
  }) async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.supportMember,
      session: session,
      body: {
        'action': 'create',
        'subject': subject,
        'body': body,
      },
    );
    return SupportCreateResult.fromJson(data);
  }

  Future<SupportMessage> send({
    required String ticketId,
    required String body,
  }) async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.supportMember,
      session: session,
      body: {
        'action': 'send',
        'ticket_id': ticketId,
        'body': body,
      },
    );
    return SupportMessage.fromJson(
      Map<String, dynamic>.from(data['message'] as Map? ?? const {}),
    );
  }

  Future<void> close(String ticketId) async {
    final session = await _requireMember();
    await api.function(
      JovxEndpoints.supportMember,
      session: session,
      body: {
        'action': 'close',
        'ticket_id': ticketId,
      },
    );
  }

  Future<SupportTicketSummary?> reconcileCreate({
    required String subject,
    required String body,
    required DateTime startedAt,
  }) async {
    final candidates = await list();
    for (final candidate in candidates) {
      if (candidate.subject != subject) continue;
      final created = candidate.createdAt;
      if (created != null &&
          created.isBefore(startedAt.subtract(const Duration(seconds: 8)))) {
        continue;
      }

      try {
        final details = await ticket(candidate.id);
        if (details.messages.isEmpty) continue;
        final first = details.messages.first;
        if (first.fromMember && first.body.trim() == body.trim()) {
          return candidate;
        }
      } catch (_) {
        // Keep checking other candidates.
      }
    }
    return null;
  }

  Future<bool> reconcileSend({
    required String ticketId,
    required String body,
    required DateTime startedAt,
  }) async {
    final details = await ticket(ticketId);
    for (final message in details.messages.reversed) {
      if (!message.fromMember || message.body.trim() != body.trim()) continue;
      final created = message.createdAt;
      if (created == null ||
          !created.isBefore(startedAt.subtract(const Duration(seconds: 8)))) {
        return true;
      }
    }
    return false;
  }

  Future<StoredSession> _requireMember() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }
}

String supportErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
    case 'MESSAGE_REQUIRED':
      return 'اكتب رسالتك قبل الإرسال.';
    case 'INVALID_MESSAGE':
      return 'الرسالة غير صالحة.';
    case 'TICKET_REQUIRED':
      return 'تعذر تحديد المحادثة.';
    case 'TICKET_NOT_FOUND':
      return 'هذه المحادثة لم تعد موجودة.';
    case 'TICKET_CLOSED':
      return 'هذه المحادثة مغلقة. افتح محادثة جديدة إذا كنت تحتاج متابعة.';
    case 'SUPPORT_LIST_FAILED':
      return 'تعذر تحميل محادثات خدمة العملاء.';
    case 'SUPPORT_TICKET_CREATE_FAILED':
    case 'SUPPORT_MESSAGE_CREATE_FAILED':
      return 'تعذر إنشاء المحادثة حالياً.';
    case 'SUPPORT_SEND_FAILED':
      return 'تعذر إرسال الرسالة حالياً.';
    case 'SUPPORT_CLOSE_FAILED':
      return 'تعذر إغلاق المحادثة حالياً.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. سنتحقق أولاً إن كانت العملية وصلت قبل إعادة الإرسال.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت وحاول مجدداً.';
    default:
      return 'تعذر إكمال العملية. حاول مرة أخرى.';
  }
}
