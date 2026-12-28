import '../../../core/localization/jovx_l10n.dart';

class SupportTicketSummary {
  final String id;
  final String subject;
  final String status;
  final DateTime? createdAt;
  final DateTime? lastMessageAt;
  final int unreadCount;

  const SupportTicketSummary({
    required this.id,
    required this.subject,
    required this.status,
    required this.createdAt,
    required this.lastMessageAt,
    required this.unreadCount,
  });

  bool get isClosed => status == 'closed';

  factory SupportTicketSummary.fromJson(Map<String, dynamic> json) {
    return SupportTicketSummary(
      id: (json['id'] ?? '').toString(),
      subject: (json['subject'] ?? jovxL10n.commonCustomerService).toString(),
      status: (json['status'] ?? '').toString(),
      createdAt: supportDate(json['created_at']),
      lastMessageAt: supportDate(json['last_message_at']),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class SupportTicket {
  final String id;
  final String subject;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastMessageAt;
  final DateTime? closedAt;

  const SupportTicket({
    required this.id,
    required this.subject,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.lastMessageAt,
    required this.closedAt,
  });

  bool get isClosed => status == 'closed';

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: (json['id'] ?? '').toString(),
      subject: (json['subject'] ?? jovxL10n.commonCustomerService).toString(),
      status: (json['status'] ?? '').toString(),
      createdAt: supportDate(json['created_at']),
      updatedAt: supportDate(json['updated_at']),
      lastMessageAt: supportDate(json['last_message_at']),
      closedAt: supportDate(json['closed_at']),
    );
  }
}

class SupportMessage {
  final String id;
  final String senderType;
  final String body;
  final DateTime? createdAt;
  final DateTime? readByMemberAt;
  final DateTime? readByAdminAt;

  const SupportMessage({
    required this.id,
    required this.senderType,
    required this.body,
    required this.createdAt,
    required this.readByMemberAt,
    required this.readByAdminAt,
  });

  bool get fromAdmin => senderType == 'admin';
  bool get fromMember => senderType == 'member';

  factory SupportMessage.fromJson(Map<String, dynamic> json) {
    return SupportMessage(
      id: (json['id'] ?? '').toString(),
      senderType: (json['sender_type'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      createdAt: supportDate(json['created_at']),
      readByMemberAt: supportDate(json['read_by_member_at']),
      readByAdminAt: supportDate(json['read_by_admin_at']),
    );
  }
}

class SupportTicketDetails {
  final SupportTicket ticket;
  final List<SupportMessage> messages;

  const SupportTicketDetails({
    required this.ticket,
    required this.messages,
  });

  factory SupportTicketDetails.fromJson(Map<String, dynamic> json) {
    final ticket = Map<String, dynamic>.from(
      json['ticket'] as Map? ?? const {},
    );
    final rows = (json['messages'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => SupportMessage.fromJson(Map<String, dynamic>.from(row)))
        .toList();

    return SupportTicketDetails(
      ticket: SupportTicket.fromJson(ticket),
      messages: rows,
    );
  }
}

class SupportCreateResult {
  final SupportTicketSummary ticket;
  final SupportMessage message;

  const SupportCreateResult({
    required this.ticket,
    required this.message,
  });

  factory SupportCreateResult.fromJson(Map<String, dynamic> json) {
    return SupportCreateResult(
      ticket: SupportTicketSummary.fromJson(
        Map<String, dynamic>.from(json['ticket'] as Map? ?? const {}),
      ),
      message: SupportMessage.fromJson(
        Map<String, dynamic>.from(json['message'] as Map? ?? const {}),
      ),
    );
  }
}

DateTime? supportDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
