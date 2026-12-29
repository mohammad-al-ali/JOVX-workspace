import 'dart:math';

import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../domain/support_models.dart';
import '../../../core/localization/jovx_l10n.dart';

/// Support conversations on the Spring API: the member's (`/member/support/tickets`) or, with
/// [SupportRepository.partner], the partner owner's (`/partner/support/tickets`).
class SupportRepository {
  final SessionStore sessions;
  final spring.JovxApi? _givenApi;
  final bool _partner;

  SupportRepository({SessionStore? sessions, spring.JovxApi? memberApi})
      : sessions = sessions ?? SessionStore(),
        _givenApi = memberApi,
        _partner = false;

  SupportRepository.partner({SessionStore? sessions, spring.JovxApi? partnerApi})
      : sessions = sessions ?? SessionStore(),
        _givenApi = partnerApi,
        _partner = true;

  /// Request ids of writes whose outcome is not known yet, so that sending the
  /// same text again repeats the request instead of writing it twice.
  static final Map<String, String> _pendingRequestIds = {};

  /// Pages of messages read for one conversation, at 100 messages each.
  static const _maxMessagePages = 20;

  Future<List<SupportTicketSummary>> list() async {
    final rows = await _call(
      (client) => client.listSupportTickets(limit: 100),
    );
    return rows
        .map(
          (row) => SupportTicketSummary(
            id: row.id,
            subject: row.subject,
            status: _status(row.status.toJson()),
            createdAt: row.createdAt.toLocal(),
            lastMessageAt: row.lastMessageAt.toLocal(),
            unreadCount: row.unreadCount,
          ),
        )
        .toList();
  }

  /// The whole conversation, oldest first. Reading does not mark it read on the
  /// server, so the newest message shown here is reported as read.
  Future<SupportTicketDetails> ticket(String id) async {
    var detail = await _call(
      (client) => client.readSupportTicket(id: id, limit: 100),
    );
    final ticket = _ticket(detail.ticket);
    var messages = detail.messages;
    for (var page = 1; detail.hasMore && messages.isNotEmpty && page < _maxMessagePages; page++) {
      final oldest = messages.first.id;
      detail = await _call(
        (client) => client.readSupportTicket(id: id, before: oldest, limit: 100),
      );
      messages = [...detail.messages, ...messages];
    }
    if (messages.isNotEmpty) {
      final newest = messages.last.id;
      try {
        await _call(
          (client) => client.markSupportTicketRead(id: id, upToMessageId: newest),
        );
      } on JovxApiException {
        // The conversation is readable; it stays unread until the next visit.
      }
    }
    return SupportTicketDetails(ticket: ticket, messages: messages.map(_message).toList());
  }

  Future<SupportCreateResult> create({
    required String subject,
    required String body,
  }) =>
      _once('create\u0000$subject\u0000$body', (requestId) async {
        final post = await _call(
          (client) => client.createSupportTicket(
            body: spring.CreateTicketRequest(requestId: requestId, subject: subject, body: body),
          ),
        );
        return SupportCreateResult(
          ticket: SupportTicketSummary(
            id: post.ticket.id,
            subject: post.ticket.subject,
            status: _status(post.ticket.status.toJson()),
            createdAt: post.ticket.createdAt.toLocal(),
            lastMessageAt: post.ticket.lastMessageAt.toLocal(),
            unreadCount: 0,
          ),
          message: _message(post.message),
        );
      });

  Future<SupportMessage> send({
    required String ticketId,
    required String body,
  }) =>
      _once('reply\u0000$ticketId\u0000$body', (requestId) async {
        final post = await _call(
          (client) => client.replyToSupportTicket(
            id: ticketId,
            body: spring.ReplyRequest(requestId: requestId, body: body),
          ),
        );
        return _message(post.message);
      });

  Future<void> close(String ticketId) => _call(
        (client) => client.closeSupportTicket(id: ticketId),
      );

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

  Future<T> _once<T>(String key, Future<T> Function(String requestId) write) async {
    final owned = '${_partner ? 'partner' : sessions.memberIdentity}\u0000$key';
    final requestId = _pendingRequestIds.putIfAbsent(owned, _newRequestId);
    try {
      final result = await write(requestId);
      _pendingRequestIds.remove(owned);
      return result;
    } on JovxApiException catch (error) {
      // A refusal is final; only an unknown outcome is worth repeating.
      final status = error.status;
      if (status != null && status < 500) _pendingRequestIds.remove(owned);
      rethrow;
    }
  }

  Future<T> _call<T>(Future<T> Function(_SupportRoutes client) request) async {
    final session = _partner ? await sessions.readPartner() : await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final spring.JovxApi api = _givenApi ?? appContainer.read(_partner ? partnerJovxApiProvider : jovxApiProvider);
    final _SupportRoutes client =
        _partner ? _PartnerRoutes(api.partnerSupportController) : _MemberRoutes(api.memberSupportController);
    try {
      return await request(client);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}

/// The screens' status words are the server's, in lower case.
String _status(String value) => value.toLowerCase();

SupportTicket _ticket(spring.SupportTicketView view) => SupportTicket(
      id: view.id,
      subject: view.subject,
      status: _status(view.status.toJson()),
      createdAt: view.createdAt.toLocal(),
      updatedAt: view.updatedAt.toLocal(),
      lastMessageAt: view.lastMessageAt.toLocal(),
      closedAt: view.closedAt?.toLocal(),
    );

SupportMessage _message(spring.SupportMessageView view) => SupportMessage(
      id: view.id,
      senderType: view.senderType.toJson() == 'MEMBER' ? 'member' : 'admin',
      body: view.body,
      createdAt: view.createdAt.toLocal(),
      readByMemberAt: view.readByMemberAt?.toLocal(),
      readByAdminAt: view.readByAdminAt?.toLocal(),
    );

/// A random (version 4) UUID.
String _newRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}

String supportErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return jovxL10n.sessionSignInExpired;
    case 'SUPPORT_SUBJECT_INVALID':
      return jovxL10n.supportSubjectInvalid;
    case 'SUPPORT_MESSAGE_INVALID':
      return jovxL10n.supportMessageInvalid;
    case 'SUPPORT_TICKET_NOT_FOUND':
      return jovxL10n.supportTicketGone;
    case 'SUPPORT_TICKET_LIMIT_REACHED':
      return jovxL10n.supportTooManyOpen;
    case 'SUPPORT_MESSAGE_LIMIT_REACHED':
    case 'RATE_LIMITED':
      return jovxL10n.supportTooManyMessages;
    case 'SUPPORT_TICKET_CLOSED':
      return jovxL10n.supportTicketClosedNotice;
    case 'NETWORK_TIMEOUT':
      return jovxL10n.supportSlowWillVerify;
    case 'NETWORK_ERROR':
      return jovxL10n.supportUnreachable;
    default:
      return jovxL10n.supportActionFailed;
  }
}

/// The same six routes, under the member's path or the partner's.
abstract interface class _SupportRoutes {
  Future<List<spring.SupportTicketSummaryView>> listSupportTickets({required int limit});
  Future<spring.SupportTicketDetailView> readSupportTicket({required String id, required int limit, String? before});
  Future<void> markSupportTicketRead({required String id, required String upToMessageId});
  Future<spring.SupportPostView> createSupportTicket({required spring.CreateTicketRequest body});
  Future<spring.SupportPostView> replyToSupportTicket({required String id, required spring.ReplyRequest body});
  Future<void> closeSupportTicket({required String id});
}

final class _MemberRoutes implements _SupportRoutes {
  const _MemberRoutes(this._client);
  final spring.MemberSupportControllerClient _client;

  @override
  Future<List<spring.SupportTicketSummaryView>> listSupportTickets({required int limit}) =>
      _client.listSupportTickets(limit: limit);
  @override
  Future<spring.SupportTicketDetailView> readSupportTicket({required String id, required int limit, String? before}) =>
      _client.readSupportTicket(id: id, limit: limit, before: before);
  @override
  Future<void> markSupportTicketRead({required String id, required String upToMessageId}) =>
      _client.markSupportTicketRead(id: id, upToMessageId: upToMessageId);
  @override
  Future<spring.SupportPostView> createSupportTicket({required spring.CreateTicketRequest body}) =>
      _client.createSupportTicket(body: body);
  @override
  Future<spring.SupportPostView> replyToSupportTicket({required String id, required spring.ReplyRequest body}) =>
      _client.replyToSupportTicket(id: id, body: body);
  @override
  Future<void> closeSupportTicket({required String id}) => _client.closeSupportTicket(id: id);
}

final class _PartnerRoutes implements _SupportRoutes {
  const _PartnerRoutes(this._client);
  final spring.PartnerSupportControllerClient _client;

  @override
  Future<List<spring.SupportTicketSummaryView>> listSupportTickets({required int limit}) =>
      _client.listPartnerSupportTickets(limit: limit);
  @override
  Future<spring.SupportTicketDetailView> readSupportTicket({required String id, required int limit, String? before}) =>
      _client.readPartnerSupportTicket(id: id, limit: limit, before: before);
  @override
  Future<void> markSupportTicketRead({required String id, required String upToMessageId}) =>
      _client.markPartnerSupportTicketRead(id: id, upToMessageId: upToMessageId);
  @override
  Future<spring.SupportPostView> createSupportTicket({required spring.CreateTicketRequest body}) =>
      _client.createPartnerSupportTicket(body: body);
  @override
  Future<spring.SupportPostView> replyToSupportTicket({required String id, required spring.ReplyRequest body}) =>
      _client.replyToPartnerSupportTicket(id: id, body: body);
  @override
  Future<void> closeSupportTicket({required String id}) => _client.closePartnerSupportTicket(id: id);
}
