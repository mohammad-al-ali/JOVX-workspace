import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../admin_notifications_providers.dart';
import '../domain/admin_notifications.dart';
import 'admin_notifications_controllers.dart';
import 'admin_notifications_strings.dart';

/// The staff inbox. Tapping a notice marks it read and hands it to
/// [onOpenNotice] (the shell opens the destination it is about).
class AdminInboxScreen extends StatefulWidget {
  const AdminInboxScreen({
    super.key,
    required this.onOpenNotice,
    this.repository,
  });

  final void Function(AdminNotice notice) onOpenNotice;
  final AdminNotificationsRepository? repository;

  @override
  State<AdminInboxScreen> createState() => _AdminInboxScreenState();
}

class _AdminInboxScreenState extends State<AdminInboxScreen> {
  static const _strings = AdminNotificationsStrings();
  late final AdminInboxController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AdminInboxController(
      widget.repository ??
          ProviderScope.containerOf(
            context,
            listen: false,
          ).read(adminNotificationsRepositoryProvider),
    )..addListener(_changed);
    _controller.load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_strings.inboxTitle),
          actions: [
            if (c.inbox.unread > 0)
              TextButton(
                onPressed: c.readAll,
                child: Text(_strings.markAllRead),
              ),
            IconButton(
              onPressed: c.loading ? null : c.load,
              icon: const Icon(Icons.refresh),
              tooltip: _strings.retry,
            ),
          ],
        ),
        body: _body(c),
      ),
    );
  }

  Widget _body(AdminInboxController c) {
    if (c.loading && c.inbox.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (c.failure != null && c.inbox.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_strings.failure(c.failure!)),
            const SizedBox(height: 12),
            FilledButton(onPressed: c.load, child: Text(_strings.retry)),
          ],
        ),
      );
    }
    if (c.inbox.items.isEmpty) {
      return Center(child: Text(_strings.emptyInbox));
    }
    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: c.inbox.items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final notice = c.inbox.items[index];
          return ListTile(
            key: ValueKey('notice-${notice.id}'),
            leading: Icon(
              notice.read
                  ? Icons.notifications_none_rounded
                  : Icons.notifications_active_rounded,
            ),
            title: Text(
              notice.title,
              style: TextStyle(
                fontWeight: notice.read ? FontWeight.w500 : FontWeight.w800,
              ),
            ),
            subtitle: Text(
              notice.body.isEmpty
                  ? _strings.kind(notice.kind)
                  : '${notice.body}\n${_strings.kind(notice.kind)}',
            ),
            isThreeLine: notice.body.isNotEmpty,
            onTap: () {
              c.read(notice);
              widget.onOpenNotice(notice);
            },
          );
        },
      ),
    );
  }
}
