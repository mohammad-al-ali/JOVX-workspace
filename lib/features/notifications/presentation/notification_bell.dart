import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/network/jovx_api.dart';
import '../data/notifications_repository.dart';
import '../services/notification_push_service.dart';
import 'notifications_screen.dart';
import '../../../core/widgets/jovx_snack.dart';

class NotificationBell extends StatefulWidget {
  final JovxController controller;
  final Duration initialLoadDelay;

  const NotificationBell({
    super.key,
    required this.controller,
    this.initialLoadDelay = Duration.zero,
  });

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final NotificationsRepository repository = NotificationsRepository();

  int unread = 0;
  bool loading = false;
  bool loadedOnce = false;
  bool pushRefreshQueued = false;

  @override
  void initState() {
    super.initState();
    JovxNotificationPushService.instance.incomingRevision.addListener(_onIncomingPush);
    unawaited(_hydrateCachedCount());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialLoadDelay.inMilliseconds <= 0) {
        unawaited(_loadCount());
        return;
      }
      unawaited(
        Future<void>.delayed(
          widget.initialLoadDelay,
          () async {
            if (!mounted) return;
            await _loadCount();
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    JovxNotificationPushService.instance.incomingRevision.removeListener(_onIncomingPush);
    super.dispose();
  }

  void _onIncomingPush() {
    if (!mounted || !widget.controller.loggedIn) return;
    if (loading) {
      pushRefreshQueued = true;
      return;
    }
    unawaited(_loadCount(force: true));
  }

  @override
  void didUpdateWidget(covariant NotificationBell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.controller.loggedIn && widget.controller.loggedIn) {
      unawaited(_hydrateCachedCount());
      unawaited(_loadCount(force: true));
    }
    if (oldWidget.controller.loggedIn && !widget.controller.loggedIn) {
      unread = 0;
      loadedOnce = false;
    }
  }


  Future<void> _hydrateCachedCount() async {
    if (!widget.controller.loggedIn) return;
    final cached = await repository.unreadCountCached();
    if (!mounted || cached == null || loadedOnce) return;
    setState(() => unread = cached.total);
  }

  Future<void> _loadCount({bool force = false}) async {
    if (!widget.controller.loggedIn || loading) return;
    if (loadedOnce && !force) return;

    loading = true;
    try {
      final count = await repository.unreadCount();
      unread = count.total;
      loadedOnce = true;
    } on JovxApiException {
      // The bell should never block the home screen.
    } catch (_) {
      // Keep home usable even if notifications are temporarily unavailable.
    } finally {
      loading = false;
      if (mounted) setState(() {});
      if (pushRefreshQueued && mounted) {
        pushRefreshQueued = false;
        unawaited(_loadCount(force: true));
      }
    }
  }

  Future<void> _open() async {
    if (!widget.controller.loggedIn) {
      showJovxSnack(context, 'الإشعارات متاحة بعد تسجيل الدخول كعضو.');
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(
          controller: widget.controller,
        ),
      ),
    );

    await _loadCount(force: true);
  }

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: unread > 0,
      largeSize: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      offset: const Offset(-1, 2),
      label: Text(
        unread > 99 ? '99+' : '$unread',
        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800),
      ),
      child: IconButton(
        tooltip: 'الإشعارات',
        onPressed: _open,
        icon: Icon(
          unread > 0
              ? Icons.notifications_active_outlined
              : Icons.notifications_none,
        ),
      ),
    );
  }
}
