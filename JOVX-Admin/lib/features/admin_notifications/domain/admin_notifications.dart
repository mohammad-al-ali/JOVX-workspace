/// What the Admin app knows about its own notifications: the inbox, the
/// registration of this phone, the delivery statistics and the per-kind
/// switches. The rules (who is told what, what is switched off) live in the
/// Spring server; nothing here decides them.
library;

enum AdminNotificationsFailure { network, sessionEnded, forbidden, invalid, unknown }

final class AdminNotificationsException implements Exception {
  const AdminNotificationsException(this.reason);
  final AdminNotificationsFailure reason;

  @override
  String toString() => 'AdminNotificationsException($reason)';
}

/// One entry of the staff inbox.
final class AdminNotice {
  const AdminNotice({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    required this.actionType,
    required this.actionValue,
  });

  final String id;
  final String kind;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;

  /// An Admin destination id (for example `support_waiting`), as the server names it.
  final String actionType;

  /// The record the notice is about (ticket, partner, request), or empty.
  final String actionValue;

  AdminNotice markedRead() => AdminNotice(
    id: id,
    kind: kind,
    title: title,
    body: body,
    read: true,
    createdAt: createdAt,
    actionType: actionType,
    actionValue: actionValue,
  );

  /// The payload shape the push tap handler already understands.
  Map<String, dynamic> get tapPayload => {
    'kind': kind,
    'action_type': actionType,
    'action_value': actionValue,
  };
}

final class AdminInbox {
  const AdminInbox({required this.unread, required this.items});
  static const empty = AdminInbox(unread: 0, items: []);

  final int unread;
  final List<AdminNotice> items;
}

/// Pushes by outcome and what recipients did with them.
final class DeliveryStatistics {
  const DeliveryStatistics({
    required this.sent,
    required this.pending,
    required this.skipped,
    required this.failed,
    required this.opened,
    required this.clicked,
    required this.destinationOpened,
  });

  final int sent;
  final int pending;
  final int skipped;
  final int failed;
  final int opened;
  final int clicked;
  final int destinationOpened;
}

enum SwitchAudience {
  member,
  partner,
  admin,
  other;

  static SwitchAudience parse(String? wire) => switch (wire) {
    'MEMBER' => member,
    'PARTNER' => partner,
    'ADMIN' => admin,
    _ => other,
  };
}

/// Whether one kind of notification is sent at all (SUPER_ADMIN only).
final class KindSwitch {
  const KindSwitch({
    required this.kind,
    required this.audience,
    required this.enabled,
  });

  final String kind;
  final SwitchAudience audience;
  final bool enabled;

  KindSwitch withEnabled(bool value) =>
      KindSwitch(kind: kind, audience: audience, enabled: value);
}

abstract interface class AdminNotificationsRepository {
  Future<AdminInbox> inbox();
  Future<void> markRead(String id);
  Future<void> markAllRead();

  Future<void> registerDevice(String token, {required bool ios});
  Future<void> forgetDevice(String token);

  Future<DeliveryStatistics> statistics();
  Future<List<KindSwitch>> switches();
  Future<List<KindSwitch>> setSwitch(String kind, {required bool enabled});
}
