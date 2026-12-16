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

class JovxNotificationPreferences {
  final bool offers;
  final bool partners;
  final bool prizes;
  final bool store;
  final bool membership;
  final bool savings;
  final bool support;
  final bool account;
  final bool orders;
  final bool quietHoursEnabled;
  final String quietStart;
  final String quietEnd;

  const JovxNotificationPreferences({
    required this.offers,
    required this.partners,
    required this.prizes,
    required this.store,
    required this.membership,
    required this.savings,
    required this.support,
    required this.account,
    required this.orders,
    required this.quietHoursEnabled,
    required this.quietStart,
    required this.quietEnd,
  });

  factory JovxNotificationPreferences.fromJson(Map<String, dynamic> json) {
    return JovxNotificationPreferences(
      offers: json['offers'] != false,
      partners: json['partners'] != false,
      prizes: json['prizes'] != false,
      store: json['store'] != false,
      membership: json['membership'] != false,
      savings: json['savings'] != false,
      support: json['support'] != false,
      account: json['account'] != false,
      orders: json['orders'] != false,
      quietHoursEnabled: json['quiet_hours_enabled'] == true,
      quietStart: (json['quiet_start'] ?? '22:00').toString().substring(0, 5),
      quietEnd: (json['quiet_end'] ?? '08:00').toString().substring(0, 5),
    );
  }

  Map<String, dynamic> toJson() => {
        'offers': offers,
        'partners': partners,
        'prizes': prizes,
        'store': store,
        'membership': membership,
        'savings': savings,
        'support': support,
        'account': account,
        'orders': orders,
        'quiet_hours_enabled': quietHoursEnabled,
        'quiet_start': quietStart,
        'quiet_end': quietEnd,
      };

  JovxNotificationPreferences copyWith({
    bool? offers,
    bool? partners,
    bool? prizes,
    bool? store,
    bool? membership,
    bool? savings,
    bool? support,
    bool? account,
    bool? orders,
    bool? quietHoursEnabled,
    String? quietStart,
    String? quietEnd,
  }) {
    return JovxNotificationPreferences(
      offers: offers ?? this.offers,
      partners: partners ?? this.partners,
      prizes: prizes ?? this.prizes,
      store: store ?? this.store,
      membership: membership ?? this.membership,
      savings: savings ?? this.savings,
      support: support ?? this.support,
      account: account ?? this.account,
      orders: orders ?? this.orders,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStart: quietStart ?? this.quietStart,
      quietEnd: quietEnd ?? this.quietEnd,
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
    );
  }

  factory JovxNotificationItem.fromJson(Map<String, dynamic> json) {
    return JovxNotificationItem(
      id: (json['id'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      kind: (json['kind'] ?? '').toString(),
      category: (json['category'] ?? _legacyCategory(json)).toString(),
      title: (json['title'] ?? 'إشعار من JOVX').toString(),
      body: (json['body'] ?? '').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
      createdAt: _date(json['created_at']),
      readAt: _date(json['read_at']),
      unread: json['unread'] == true,
      route: (json['route'] ?? '').toString(),
      actionType: (json['action_type'] ?? json['route'] ?? '').toString(),
      actionValue: (json['action_value'] ?? '').toString(),
      priority: (json['priority'] ?? 'normal').toString(),
      campaignId: (json['campaign_id'] ?? '').toString(),
      ticketId: (json['ticket_id'] ?? '').toString(),
      subject: (json['subject'] ?? '').toString(),
      productCode: (json['product_code'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
    );
  }
}

class JovxNotificationsSnapshot {
  final JovxNotificationCount unread;
  final List<JovxNotificationItem> rows;
  /// Null when they could not be loaded: the inbox shows without them, and they
  /// must not be edited, or saving would replace the stored ones with defaults.
  final JovxNotificationPreferences? preferences;
  final bool hasMore;
  final String? nextBeforeDate;
  final String? nextBeforeId;

  const JovxNotificationsSnapshot({
    required this.unread,
    required this.rows,
    required this.preferences,
    this.hasMore = false,
    this.nextBeforeDate,
    this.nextBeforeId,
  });

  factory JovxNotificationsSnapshot.fromJson(Map<String, dynamic> json) {
    final unread = Map<String, dynamic>.from(json['unread'] as Map? ?? const {});
    final preferences = Map<String, dynamic>.from(
      json['preferences'] as Map? ?? const {},
    );
    final rows = (json['rows'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => JovxNotificationItem.fromJson(Map<String, dynamic>.from(row)))
        .toList();

    return JovxNotificationsSnapshot(
      unread: JovxNotificationCount.fromJson(unread),
      rows: rows,
      preferences: JovxNotificationPreferences.fromJson(preferences),
      hasMore: json['has_more'] == true,
      nextBeforeDate: json['next_before_date'] as String?,
      nextBeforeId: json['next_before_id'] as String?,
    );
  }
}

String _legacyCategory(Map<String, dynamic> json) {
  switch ((json['source'] ?? '').toString()) {
    case 'support': return 'support';
    case 'rewards': return 'prizes';
    case 'store': return 'store';
    default: return 'general';
  }
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
