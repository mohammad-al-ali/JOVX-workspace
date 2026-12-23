/// Push data from the Spring API is camelCase; the app's router reads the
/// older snake_case names. Adds the older name beside each new one, never
/// replacing a value that is already there.
Map<String, dynamic> normalizeNotificationPayload(Map<String, dynamic> payload) {
  const names = {
    'actionType': 'action_type',
    'actionValue': 'action_value',
    'notificationId': 'notification_id',
    'ticketId': 'ticket_id',
  };
  final result = Map<String, dynamic>.from(payload);
  names.forEach((current, older) {
    final value = payload[current];
    if (value != null && (result[older] ?? '').toString().isEmpty) result[older] = value;
  });
  return result;
}

/// Whether a foreground push goes to the important channel. The Spring API says
/// so with `priority`. The lowercase categories are matched exactly: older
/// partner pushes use them, the Spring API's uppercase ones do not match.
bool isImportantNotificationPayload(Map<String, dynamic> data) {
  final priority = (data['priority'] ?? '').toString().toLowerCase();
  final kind = (data['kind'] ?? '').toString().toLowerCase();
  final category = (data['category'] ?? '').toString();
  return priority == 'high' ||
      priority == 'critical' ||
      kind == 'order_status' ||
      kind == 'reward_won' ||
      category == 'orders' ||
      category == 'prizes' ||
      category == 'account';
}

/// The kinds of the points store's notices (reserved, reminder, expired,
/// delivered, cancelled). Lowercase, as the app reads kinds.
const rewardNoticeKinds = {
  'reward_reserved',
  'reward_reminder',
  'reward_expired',
  'reward_delivered',
  'reward_cancelled',
};
