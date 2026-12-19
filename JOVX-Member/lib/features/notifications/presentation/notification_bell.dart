import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/widgets/jovx_v3_chrome.dart';
import '../data/notifications_repository.dart';
import '../services/notification_push_service.dart';
import 'notifications_screen.dart';
import '../../../core/widgets/jovx_snack.dart';

class NotificationBell extends StatefulWidget {
  final JovxController controller;
  final Duration initialLoadDelay;

  /// A circle matching the account button, with a red count badge. On the
  /// dark green panel it is cream on green, elsewhere green on light mint.
  final bool onDark;

  const NotificationBell({
    super.key,
    required this.controller,
    this.initialLoadDelay = Duration.zero,
    this.onDark = false,
  });

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell>
    with SingleTickerProviderStateMixin {
  static const _cream = Color(0xFFFFF9EE);
  static const _forest = Color(0xFF07543B);

  final NotificationsRepository repository = NotificationsRepository();

  /// One short swing of the bell every few seconds while there is news.
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final Animation<double> _ringTurns = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0), weight: 86),
    TweenSequenceItem(tween: Tween(begin: 0, end: .04), weight: 3),
    TweenSequenceItem(tween: Tween(begin: .04, end: -.033), weight: 4),
    TweenSequenceItem(tween: Tween(begin: -.033, end: .017), weight: 4),
    TweenSequenceItem(tween: Tween(begin: .017, end: 0), weight: 3),
  ]).animate(_ring);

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
    _ring.dispose();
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
          offerNotificationsPermission: true,
        ),
      ),
    );

    await _loadCount(force: true);
  }

  Widget _buildCircle(BuildContext context) {
    final onDark = widget.onDark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final ring = unread > 0 && !reduceMotion;
    if (ring && !_ring.isAnimating) {
      _ring.repeat();
    } else if (!ring && _ring.isAnimating) {
      _ring.reset();
    }
    final label = unread > 99 ? '99+' : '$unread';
    return Tooltip(
      message: 'الإشعارات',
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Same circle as the account button next to the logo.
          Material(
            color: onDark ? const Color(0x24FFF9EE) : JovxV3CircleAction.fill,
            shape: CircleBorder(
              side: BorderSide(
                color: onDark
                    ? const Color(0x40FFF9EE)
                    : JovxV3CircleAction.ring,
              ),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _open,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: RotationTransition(
                    turns: _ringTurns,
                    alignment: const Alignment(0, -.8),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      size: 23,
                      color: onDark ? _cream : JovxColors.evergreen,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (unread > 0)
            PositionedDirectional(
              end: -3,
              top: -3,
              child: IgnorePointer(
                child: Container(
                  key: const Key('notification-bell-badge'),
                  constraints: const BoxConstraints(minWidth: 19),
                  height: 19,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    // The count stays red so it reads as news (owner, 2026-12-02).
                    color: JovxColors.error,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: onDark ? _forest : JovxColors.softWhite,
                      width: 2,
                    ),
                  ),
                  child: Text(
                    label,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      height: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _buildCircle(context);
}
