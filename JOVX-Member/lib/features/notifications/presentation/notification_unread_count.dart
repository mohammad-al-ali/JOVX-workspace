import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/app/jovx_controller.dart';
import '../data/notifications_repository.dart';
import '../services/notification_push_service.dart';

/// The number of unread notifications the bell shows, for the whole member
/// shell: one object, owned by the shell, read by the bell of every page.
///
/// It holds what the bell of each tab used to hold: the cached count first,
/// then the server's; a new count when a push arrives; a new count when the
/// notifications page closes or the app returns to the foreground ([refresh]); zero at sign-out and a reload at
/// sign-in. A failed request is dropped without a word: the bell must never
/// block a page. Opening a page never asks anything: only the events above do.
class NotificationUnreadCount extends ChangeNotifier
    implements ValueListenable<int> {
  NotificationUnreadCount({
    required this.controller,
    NotificationsRepository? repository,
    ValueListenable<int>? incoming,
    this.firstLoadDelay = Duration.zero,
  }) : repository = repository ?? NotificationsRepository(),
       _incoming =
           incoming ?? JovxNotificationPushService.instance.incomingRevision;

  final JovxController controller;
  final NotificationsRepository repository;
  final ValueListenable<int> _incoming;

  /// How long after [start] the first request waits, so it does not compete
  /// with the app's start-up.
  final Duration firstLoadDelay;

  int _count = 0;
  bool _loading = false;
  bool _loadedOnce = false;
  bool _queued = false;
  bool _started = false;
  bool _disposed = false;
  bool _wasSignedIn = false;

  /// Counts sign-ins and sign-outs, so an answer that arrives for an account
  /// that has since left is dropped.
  int _epoch = 0;
  Timer? _firstLoad;

  @override
  int get value => _count;

  /// Starts listening and asks for the first count. Call it once.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _wasSignedIn = controller.loggedIn;
    controller.addListener(_controllerChanged);
    _incoming.addListener(_pushArrived);
    unawaited(_hydrateCached());
    _firstLoad = Timer(firstLoadDelay, () {
      _firstLoad = null;
      unawaited(refresh(force: false));
    });
  }

  /// Asks the server for the count. A request already on its way is followed
  /// by one more, so the answer is never older than the event that asked.
  Future<void> refresh({bool force = true}) async {
    if (_disposed || !controller.loggedIn) return;
    if (_loading) {
      if (force) _queued = true;
      return;
    }
    if (_loadedOnce && !force) return;

    _loading = true;
    final epoch = _epoch;
    try {
      final answer = await repository.unreadCount();
      if (_disposed || epoch != _epoch) return;
      _loadedOnce = true;
      _set(answer.total);
    } catch (_) {
      // The bell never blocks a page: the count stays as it was.
    } finally {
      _loading = false;
      if (_queued && !_disposed) {
        _queued = false;
        unawaited(refresh());
      }
    }
  }

  Future<void> _hydrateCached() async {
    if (!controller.loggedIn) return;
    final epoch = _epoch;
    try {
      final cached = await repository.unreadCountCached();
      if (_disposed || epoch != _epoch || cached == null || _loadedOnce) return;
      _set(cached.total);
    } catch (_) {
      // No cache is no news.
    }
  }

  void _pushArrived() {
    if (_disposed || !controller.loggedIn) return;
    unawaited(refresh());
  }

  void _controllerChanged() {
    final signedIn = controller.loggedIn;
    if (signedIn == _wasSignedIn) return;
    _wasSignedIn = signedIn;
    _epoch++;
    _loadedOnce = false;
    _queued = false;
    if (signedIn) {
      unawaited(_hydrateCached());
      unawaited(refresh());
    } else {
      _set(0);
    }
  }

  void _set(int next) {
    if (next == _count) return;
    _count = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _firstLoad?.cancel();
    if (_started) {
      controller.removeListener(_controllerChanged);
      _incoming.removeListener(_pushArrived);
    }
    super.dispose();
  }
}
