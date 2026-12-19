import 'notification_receipt.dart';

class JovxNotificationCount {
  final int total;
  final int store;
  final int support;
  final int rewards;
  final int jovx;

  const JovxNotificationCount({
    required this.total,
    required this.store,
    required this.support,
    required this.rewards,
    required this.jovx,
  });

  factory JovxNotificationCount.fromJson(Map<String, dynamic> json) {
    return JovxNotificationCount(
      total: (json['total'] as num?)?.toInt() ?? 0,
      store: (json['store'] as num?)?.toInt() ?? 0,
      support: (json['support'] as num?)?.toInt() ?? 0,
      rewards: (json['rewards'] as num?)?.toInt() ?? 0,
      jovx: (json['jovx'] as num?)?.toInt() ?? 0,
    );
  }
}

class JovxNotificationItem {
  final String id;
  final String source;
  final String kind;
  final String category;
  final String title;
  final String body;
  final String imageUrl;
  final DateTime? createdAt;
  final DateTime? readAt;
  final bool unread;
  final String route;
  final String actionType;
  final String actionValue;
  final String priority;
  final String campaignId;
  final String ticketId;
  final String subject;
  final String productCode;
  final String productName;

  /// The numbers of a purchase notice (`sale_receipt`); null on any other
  /// notification, and on a purchase notice sent before the server added them.
  final NotificationReceipt? receipt;

  const JovxNotificationItem({
    required this.id,
    required this.source,
    required this.kind,
    required this.category,
    required this.title,
    required this.body,
    required this.imageUrl,
    required this.createdAt,
    required this.readAt,
    required this.unread,
    required this.route,
    required this.actionType,
    required this.actionValue,
    required this.priority,
    required this.campaignId,
    required this.ticketId,
    required this.subject,
    required this.productCode,
    required this.productName,
    this.receipt,
  });

  JovxNotificationItem copyWith({bool? unread, DateTime? readAt}) {
    return JovxNotificationItem(
      id: id,
      source: source,
      kind: kind,
      category: category,
      title: title,
      body: body,
      imageUrl: imageUrl,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
      unread: unread ?? this.unread,
      route: route,
      actionType: actionType,
      actionValue: actionValue,
      priority: priority,
      campaignId: campaignId,
      ticketId: ticketId,
      subject: subject,
      productCode: productCode,
      productName: productName,
      receipt: receipt,
    );
  }
}

class JovxNotificationsSnapshot {
  final JovxNotificationCount unread;
  final List<JovxNotificationItem> rows;
  final bool hasMore;
  final String? nextBeforeDate;
  final String? nextBeforeId;

  const JovxNotificationsSnapshot({
    required this.unread,
    required this.rows,
    this.hasMore = false,
    this.nextBeforeDate,
    this.nextBeforeId,
  });
}
