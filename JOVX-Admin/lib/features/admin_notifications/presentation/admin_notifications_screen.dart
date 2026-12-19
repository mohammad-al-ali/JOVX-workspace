import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/admin_destination.dart';
import '../../admin_messages/admin_messages_providers.dart';
import '../../admin_messages/domain/admin_messages.dart';
import '../../admin_messages/presentation/admin_compose_screen.dart';
import '../../admin_messages/presentation/admin_messages_controller.dart';
import '../../admin_messages/presentation/admin_messages_strings.dart';
import '../../notifications/admin_push_service.dart';
import '../admin_notifications_providers.dart';
import '../domain/admin_notifications.dart';
import 'admin_inbox_tab.dart';
import 'admin_notifications_controllers.dart';
import 'admin_notifications_strings.dart';
import 'admin_sent_tab.dart';
import 'delivery_stats_screen.dart';
import 'kind_switches_screen.dart';

enum AdminNotificationsTab { inbox, sent }

enum _MenuAction { stats, switches }

/// The one notifications screen of the Admin app: the staff inbox, and for
/// staff who may send, the messages already sent and a button to write a new
/// one. Who may send is decided by the server; [canSend] and [canSwitchKinds]
/// only decide what is shown.
class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({
    super.key,
    required this.onOpenNotice,
    this.canSend = false,
    this.canSwitchKinds = false,
    this.initialTab = AdminNotificationsTab.inbox,
    this.repository,
    this.messagesRepository,
    this.incoming,
    this.clock = DateTime.now,
  });

  /// Called with the tapped notice (already marked read) so the shell opens
  /// the destination it is about.
  final void Function(AdminNotice notice) onOpenNotice;

  /// Shows the «المرسَل» tab and the «إرسال رسالة» button (staff who may send).
  final bool canSend;

  /// Shows the on/off switches of the notification kinds (SUPER_ADMIN only).
  final bool canSwitchKinds;

  /// Without [canSend] there is only the inbox, whatever is asked here.
  final AdminNotificationsTab initialTab;

  final AdminNotificationsRepository? repository;
  final AdminMessagesRepository? messagesRepository;

  /// Changes whenever a push arrives (the inbox reloads); the push service's by default.
  final ValueListenable<int>? incoming;
  final DateTime Function() clock;

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen>
    with SingleTickerProviderStateMixin {
  static const _strings = AdminNotificationsStrings();
  static const _messageStrings = AdminMessagesStrings();

  late final AdminInboxController _inbox;
  AdminMessagesController? _messages;
  late final TabController _tabs;
  late final ValueListenable<int> _incoming =
      widget.incoming ?? AdminPushService.instance.incomingRevision;

  @override
  void initState() {
    super.initState();
    _incoming.addListener(_onPush);
    _inbox = AdminInboxController(
      widget.repository ??
          ProviderScope.containerOf(
            context,
            listen: false,
          ).read(adminNotificationsRepositoryProvider),
    )..addListener(_changed);
    _inbox.load();
    if (widget.canSend) {
      _messages = AdminMessagesController(
        widget.messagesRepository ??
            ProviderScope.containerOf(
              context,
              listen: false,
            ).read(adminMessagesRepositoryProvider),
      )..addListener(_changed);
      _messages!.loadHistory();
    }
    _tabs = TabController(
      length: widget.canSend ? 2 : 1,
      vsync: this,
      initialIndex:
          widget.canSend && widget.initialTab == AdminNotificationsTab.sent
          ? 1
          : 0,
    )..addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// A push may be about a notice this inbox does not have yet.
  void _onPush() => _inbox.load();

  void _refresh() => _tabs.index == 0 ? _inbox.load() : _messages?.loadHistory();

  bool get _refreshing =>
      _tabs.index == 0 ? _inbox.loading : (_messages?.loadingHistory ?? false);

  @override
  void dispose() {
    _incoming.removeListener(_onPush);
    _tabs.dispose();
    _messages
      ?..removeListener(_changed)
      ..dispose();
    _inbox
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  /// Marks the notice read, then hands it to the shell. A notice that points
  /// at a main tab would change the tab behind this screen, so this screen
  /// closes first.
  ///
  /// Closing the screen makes the bell recount, so for a main tab the server's
  /// answer to "mark read" is awaited first (the destination opens either way,
  /// also when marking failed). Any other destination opens at once, on top.
  Future<void> _open(AdminNotice notice) async {
    final read = _inbox.read(notice);
    final intent = AdminRouteIntent.fromPayload(notice.tapPayload);
    if (AdminDestinationRegistry.isRoot(intent.destination)) {
      await read;
      if (mounted) Navigator.of(context).pop();
    }
    widget.onOpenNotice(notice);
  }

  Future<void> _compose() async {
    final messages = _messages;
    if (messages == null) return;
    final reached = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => AdminComposeScreen(controller: messages),
      ),
    );
    if (reached == null || !mounted) return;
    _tabs.animateTo(1);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_messageStrings.sent(reached))));
  }

  void _onMenu(_MenuAction action) {
    final page = switch (action) {
      _MenuAction.stats => const DeliveryStatsScreen(),
      _MenuAction.switches => const KindSwitchesScreen(),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final inboxTabIsOpen = _tabs.index == 0;
    final menuItems = <PopupMenuEntry<_MenuAction>>[
      if (widget.canSend)
        PopupMenuItem(
          value: _MenuAction.stats,
          child: Text(_strings.statsTitle),
        ),
      if (widget.canSwitchKinds)
        PopupMenuItem(
          value: _MenuAction.switches,
          child: Text(_strings.switchesTitle),
        ),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_strings.screenTitle),
          actions: [
            if (inboxTabIsOpen && _inbox.inbox.unread > 0)
              TextButton(
                onPressed: _inbox.readAll,
                child: Text(_strings.markAllRead),
              ),
            IconButton(
              onPressed: _refreshing ? null : _refresh,
              icon: const Icon(Icons.refresh),
              tooltip: _strings.refresh,
            ),
            if (menuItems.isNotEmpty)
              PopupMenuButton<_MenuAction>(
                key: const ValueKey('notifications-menu'),
                tooltip: _strings.moreMenuTooltip,
                onSelected: _onMenu,
                itemBuilder: (_) => menuItems,
              ),
          ],
          bottom: widget.canSend
              ? TabBar(
                  controller: _tabs,
                  tabs: [
                    Tab(text: _strings.inboxTab(_inbox.inbox.unread)),
                    Tab(text: _strings.tabSent),
                  ],
                )
              : null,
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            AdminInboxTab(
              controller: _inbox,
              onOpen: _open,
              clock: widget.clock,
            ),
            if (_messages != null) AdminSentTab(controller: _messages!),
          ],
        ),
        bottomNavigationBar: widget.canSend
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    key: const ValueKey('compose-button'),
                    onPressed: _compose,
                    icon: const Icon(Icons.send_outlined),
                    label: Text(_strings.composeButton),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
