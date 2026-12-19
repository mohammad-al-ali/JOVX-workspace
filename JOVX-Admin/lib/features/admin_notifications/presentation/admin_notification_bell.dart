import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notifications/admin_push_service.dart';
import '../admin_notifications_providers.dart';
import '../domain/admin_notifications.dart';
import '../../admin_messages/domain/admin_messages.dart';
import 'admin_notifications_screen.dart';
import 'admin_notifications_strings.dart';

/// The bell in the shell's bar: shows the unread count, refreshes when a push
/// arrives, and opens the notifications screen.
class AdminNotificationBell extends ConsumerStatefulWidget {
  const AdminNotificationBell({
    super.key,
    required this.onOpenNotice,
    this.canSend = false,
    this.canSwitchKinds = false,
    this.repository,
    this.messagesRepository,
    this.incoming,
  });

  final void Function(AdminNotice notice) onOpenNotice;

  /// The staff member may send messages (the «المرسَل» tab and send button).
  final bool canSend;

  /// The staff member may switch notification kinds on and off (SUPER_ADMIN).
  final bool canSwitchKinds;
  final AdminNotificationsRepository? repository;
  final AdminMessagesRepository? messagesRepository;

  /// Changes whenever a push arrives; the push service's by default.
  final ValueListenable<int>? incoming;

  @override
  ConsumerState<AdminNotificationBell> createState() =>
      _AdminNotificationBellState();
}

class _AdminNotificationBellState extends ConsumerState<AdminNotificationBell>
    with WidgetsBindingObserver {
  static const _strings = AdminNotificationsStrings();
  late final AdminNotificationsRepository _repository =
      widget.repository ?? ref.read(adminNotificationsRepositoryProvider);
  late final ValueListenable<int> _incoming =
      widget.incoming ?? AdminPushService.instance.incomingRevision;
  int unread = 0;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _incoming.addListener(_refresh);
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  /// A phone coming back from the background may have missed pushes.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _incoming.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _refresh() async {
    final revision = ++_revision;
    try {
      final inbox = await _repository.inbox();
      if (mounted && revision == _revision) setState(() => unread = inbox.unread);
    } catch (_) {
      // The count is a hint; the inbox itself shows the failure.
    }
  }

  Future<void> _open() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminNotificationsScreen(
          repository: _repository,
          messagesRepository: widget.messagesRepository,
          incoming: _incoming,
          canSend: widget.canSend,
          canSwitchKinds: widget.canSwitchKinds,
          onOpenNotice: widget.onOpenNotice,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _strings.inboxTooltip,
      onPressed: _open,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}
