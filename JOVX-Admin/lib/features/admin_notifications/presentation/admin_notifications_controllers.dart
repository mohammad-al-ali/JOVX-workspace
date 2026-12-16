import 'package:flutter/foundation.dart';

import '../domain/admin_notifications.dart';

AdminNotificationsFailure _failureOf(Object error) =>
    error is AdminNotificationsException
    ? error.reason
    : AdminNotificationsFailure.unknown;

/// The staff inbox: the list, the unread count and what reading changes.
final class AdminInboxController extends ChangeNotifier {
  AdminInboxController(this.repository);

  final AdminNotificationsRepository repository;
  AdminInbox inbox = AdminInbox.empty;
  bool loading = false;
  AdminNotificationsFailure? failure;
  int _revision = 0;
  bool _disposed = false;

  Future<void> load() async {
    final revision = ++_revision;
    loading = true;
    failure = null;
    _notify();
    try {
      final loaded = await repository.inbox();
      if (revision != _revision) return;
      inbox = loaded;
    } catch (error) {
      if (revision != _revision) return;
      failure = _failureOf(error);
    } finally {
      if (revision == _revision) {
        loading = false;
        _notify();
      }
    }
  }

  /// Marks one notice read at once; the server is told in the background, and
  /// a refusal puts it back so the count never lies.
  Future<void> read(AdminNotice notice) async {
    if (notice.read) return;
    final before = inbox;
    inbox = AdminInbox(
      unread: before.unread > 0 ? before.unread - 1 : 0,
      items: [
        for (final n in before.items) n.id == notice.id ? n.markedRead() : n,
      ],
    );
    _notify();
    try {
      await repository.markRead(notice.id);
    } catch (_) {
      inbox = before;
      _notify();
    }
  }

  Future<void> readAll() async {
    final before = inbox;
    inbox = AdminInbox(
      unread: 0,
      items: [for (final n in before.items) n.markedRead()],
    );
    _notify();
    try {
      await repository.markAllRead();
    } catch (error) {
      inbox = before;
      failure = _failureOf(error);
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Delivery statistics (read only).
final class DeliveryStatisticsController extends ChangeNotifier {
  DeliveryStatisticsController(this.repository);

  final AdminNotificationsRepository repository;
  DeliveryStatistics? statistics;
  bool loading = false;
  AdminNotificationsFailure? failure;
  int _revision = 0;
  bool _disposed = false;

  Future<void> load() async {
    final revision = ++_revision;
    loading = true;
    failure = null;
    _notify();
    try {
      final loaded = await repository.statistics();
      if (revision != _revision) return;
      statistics = loaded;
    } catch (error) {
      if (revision != _revision) return;
      failure = _failureOf(error);
    } finally {
      if (revision == _revision) {
        loading = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The per-kind switches. A switch moves at once and goes back if the server refuses.
final class KindSwitchesController extends ChangeNotifier {
  KindSwitchesController(this.repository);

  final AdminNotificationsRepository repository;
  List<KindSwitch> switches = const [];
  bool loading = false;
  AdminNotificationsFailure? failure;
  final _changing = <String>{};
  int _revision = 0;
  bool _disposed = false;

  bool isChanging(String kind) => _changing.contains(kind);

  Future<void> load() async {
    final revision = ++_revision;
    loading = true;
    failure = null;
    _notify();
    try {
      final loaded = await repository.switches();
      if (revision != _revision) return;
      switches = loaded;
    } catch (error) {
      if (revision != _revision) return;
      failure = _failureOf(error);
    } finally {
      if (revision == _revision) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> set(KindSwitch item, bool enabled) async {
    if (!_changing.add(item.kind)) return;
    final before = switches;
    switches = [
      for (final s in before) s.kind == item.kind ? s.withEnabled(enabled) : s,
    ];
    failure = null;
    _notify();
    try {
      final confirmed = await repository.setSwitch(item.kind, enabled: enabled);
      if (confirmed.isNotEmpty) switches = confirmed;
    } catch (error) {
      switches = before;
      failure = _failureOf(error);
    } finally {
      _changing.remove(item.kind);
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
