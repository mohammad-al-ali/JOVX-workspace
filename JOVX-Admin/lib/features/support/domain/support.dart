/// Customer-service conversations as administration sees them (Spring `/admin/support/tickets`).
library;

enum SupportTicketStatus {
  waitingSupport('WAITING_SUPPORT', 'waiting_support'),
  waitingMember('WAITING_MEMBER', 'waiting_member'),
  closed('CLOSED', 'closed');

  const SupportTicketStatus(this.wire, this.key);

  /// The server's word.
  final String wire;

  /// The app's lower-case key, used by routes, filters and status labels.
  final String key;

  /// An unknown value is shown as waiting for support, so it is never hidden as closed.
  static SupportTicketStatus fromWire(String value) =>
      values.firstWhere((s) => s.wire == value, orElse: () => waitingSupport);

  /// Null for an empty or unknown key ("all").
  static SupportTicketStatus? fromKey(String value) {
    final key = value.trim().toLowerCase();
    for (final status in values) {
      if (status.key == key) return status;
    }
    return null;
  }
}

/// Who a ticket belongs to: a member, or with [partner] a partner's owner (then [name] is the
/// store's and there is no [number]). Any part may be missing (an erased or incomplete profile).
final class SupportMember {
  const SupportMember({required this.id, this.number, this.name, this.phone, this.partner = false});

  final String id;
  final String? number;
  final String? name;
  final String? phone;
  final bool partner;
}

/// One line of the tickets list.
final class SupportTicketSummary {
  const SupportTicketSummary({
    required this.id,
    required this.subject,
    required this.status,
    required this.createdAt,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.member,
  });

  final String id;
  final String subject;
  final SupportTicketStatus status;
  final DateTime createdAt;
  final DateTime lastMessageAt;

  /// Member messages no administrator has marked read.
  final int unreadCount;
  final SupportMember member;
}

final class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.subject,
    required this.status,
    required this.createdAt,
    required this.lastMessageAt,
    required this.member,
    this.closedAt,
  });

  final String id;
  final String subject;
  final SupportTicketStatus status;
  final DateTime createdAt;
  final DateTime lastMessageAt;
  final DateTime? closedAt;
  final SupportMember member;

  bool get isClosed => status == SupportTicketStatus.closed;
}

final class SupportMessage {
  const SupportMessage({required this.id, required this.fromSupport, required this.body, required this.createdAt});

  final String id;

  /// False for the member's own messages.
  final bool fromSupport;
  final String body;
  final DateTime createdAt;
}

/// A ticket with its latest messages, oldest first.
final class SupportConversation {
  const SupportConversation({required this.ticket, required this.messages, required this.hasMore});

  final SupportTicket ticket;
  final List<SupportMessage> messages;

  /// Older messages exist beyond [messages].
  final bool hasMore;
}

abstract interface class AdminSupportRepository {
  /// Newest activity first; [status] null lists every ticket.
  Future<List<SupportTicketSummary>> listTickets({SupportTicketStatus? status, int limit = 100, int offset = 0});

  Future<SupportConversation> readTicket(String id);

  /// Answers the member. Repeating a call that failed without an answer sends the message once.
  Future<SupportTicket> reply(String id, String body);

  /// Marks the member's messages up to [upToMessageId] as read by support.
  Future<void> markRead(String id, {String? upToMessageId});

  Future<SupportTicket> close(String id);

  Future<SupportTicket> reopen(String id);
}

enum SupportFailureKind {
  ticketNotFound,
  ticketClosed,
  ticketLimitReached,
  invalidMessage,
  invalid,
  unauthenticated,
  forbidden,
  network,
  unknown,
}

final class SupportFailure implements Exception {
  const SupportFailure(this.kind);

  /// From the server's error [code] and the HTTP [status] (0 when no response was received).
  factory SupportFailure.fromCode(String code, {int status = -1}) => SupportFailure(switch (code) {
    'SUPPORT_TICKET_NOT_FOUND' => SupportFailureKind.ticketNotFound,
    'SUPPORT_TICKET_CLOSED' => SupportFailureKind.ticketClosed,
    'SUPPORT_TICKET_LIMIT_REACHED' => SupportFailureKind.ticketLimitReached,
    'SUPPORT_MESSAGE_INVALID' => SupportFailureKind.invalidMessage,
    'INVALID' || 'INVALID_REQUEST' => SupportFailureKind.invalid,
    'FORBIDDEN' => SupportFailureKind.forbidden,
    'NETWORK_UNAVAILABLE' || 'NETWORK_TIMEOUT' || 'REQUEST_CANCELLED' => SupportFailureKind.network,
    _ => switch (status) {
      0 => SupportFailureKind.network,
      401 => SupportFailureKind.unauthenticated,
      403 => SupportFailureKind.forbidden,
      404 => SupportFailureKind.ticketNotFound,
      _ => SupportFailureKind.unknown,
    },
  });

  final SupportFailureKind kind;

  @override
  String toString() => 'SupportFailure(${kind.name})';
}
