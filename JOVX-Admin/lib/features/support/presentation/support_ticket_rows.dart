import '../domain/support.dart';

/// A ticket as the map-driven screens (home work queue, weekly records, notification targets) read it.
/// Keys follow those screens' row shape; values come from the typed ticket.
Map<String, dynamic> supportTicketRow(SupportTicketSummary ticket) => {
  'id': ticket.id,
  'subject': ticket.subject,
  'status': ticket.status.key,
  'unread_count': ticket.unreadCount,
  'created_at': ticket.createdAt,
  'last_message_at': ticket.lastMessageAt,
  'member': {
    'id': ticket.member.id,
    'full_name': ticket.member.name ?? '',
    'member_number': ticket.member.number ?? '',
  },
};
