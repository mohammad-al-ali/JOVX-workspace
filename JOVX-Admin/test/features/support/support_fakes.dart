import 'package:jovx_admin_flutter/features/support/domain/support.dart';

/// An in-memory [AdminSupportRepository] that records every call.
class FakeAdminSupportRepository implements AdminSupportRepository {
  FakeAdminSupportRepository({List<SupportTicketSummary>? tickets, this.conversation}) : tickets = tickets ?? [];

  final List<SupportTicketSummary> tickets;
  SupportConversation? conversation;

  /// Thrown by the next call, then cleared.
  SupportFailure? failNext;

  /// Every mark-read fails while set.
  bool failMarkRead = false;

  final calls = <String>[];
  int get listCalls => calls.where((c) => c.startsWith('list')).length;

  void _maybeFail() {
    final failure = failNext;
    if (failure != null) {
      failNext = null;
      throw failure;
    }
  }

  @override
  Future<List<SupportTicketSummary>> listTickets({SupportTicketStatus? status, int limit = 100, int offset = 0}) async {
    calls.add('list:${status?.wire ?? 'ALL'}');
    _maybeFail();
    return [
      for (final t in tickets)
        if (status == null || t.status == status) t,
    ];
  }

  @override
  Future<SupportConversation> readTicket(String id) async {
    calls.add('read:$id');
    _maybeFail();
    return conversation!;
  }

  @override
  Future<SupportTicket> reply(String id, String body) async {
    calls.add('reply:$id:$body');
    _maybeFail();
    return _withStatus(SupportTicketStatus.waitingMember);
  }

  @override
  Future<void> markRead(String id, {String? upToMessageId}) async {
    calls.add('markRead:$id:$upToMessageId');
    _maybeFail();
    if (failMarkRead) throw const SupportFailure(SupportFailureKind.network);
  }

  @override
  Future<SupportTicket> close(String id) async {
    calls.add('close:$id');
    _maybeFail();
    return _withStatus(SupportTicketStatus.closed);
  }

  @override
  Future<SupportTicket> reopen(String id) async {
    calls.add('reopen:$id');
    _maybeFail();
    return _withStatus(SupportTicketStatus.waitingSupport);
  }

  SupportTicket _withStatus(SupportTicketStatus status) {
    final current = conversation!;
    final ticket = SupportTicket(
      id: current.ticket.id,
      subject: current.ticket.subject,
      status: status,
      createdAt: current.ticket.createdAt,
      lastMessageAt: current.ticket.lastMessageAt,
      member: current.ticket.member,
    );
    conversation = SupportConversation(ticket: ticket, messages: current.messages, hasMore: current.hasMore);
    return ticket;
  }
}

SupportTicketSummary supportSummary({
  String id = 't1',
  String subject = 'Card not working',
  SupportTicketStatus status = SupportTicketStatus.waitingSupport,
  int unread = 0,
  DateTime? lastMessageAt,
}) => SupportTicketSummary(
  id: id,
  subject: subject,
  status: status,
  createdAt: DateTime.utc(2026, 12, 1, 9),
  lastMessageAt: lastMessageAt ?? DateTime.utc(2026, 12, 1, 10),
  unreadCount: unread,
  member: const SupportMember(id: 'm1', number: 'J-100', name: 'Sara', phone: '0999'),
);

SupportConversation supportConversation({
  SupportTicketStatus status = SupportTicketStatus.waitingSupport,
  List<SupportMessage>? messages,
}) => SupportConversation(
  ticket: SupportTicket(
    id: 't1',
    subject: 'Card not working',
    status: status,
    createdAt: DateTime.utc(2026, 12, 1, 9),
    lastMessageAt: DateTime.utc(2026, 12, 1, 10),
    member: const SupportMember(id: 'm1', number: 'J-100', name: 'Sara', phone: '0999'),
  ),
  messages:
      messages ??
      [
        SupportMessage(id: 'a', fromSupport: false, body: 'Hello', createdAt: DateTime.utc(2026, 12, 1, 9)),
        SupportMessage(id: 'b', fromSupport: true, body: 'Hi Sara', createdAt: DateTime.utc(2026, 12, 1, 10)),
      ],
  hasMore: false,
);
