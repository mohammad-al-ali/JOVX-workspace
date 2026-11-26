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
