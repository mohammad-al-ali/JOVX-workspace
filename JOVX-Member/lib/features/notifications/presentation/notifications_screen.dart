import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_shell_strings.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_models.dart';
import '../services/notification_permission_gateway.dart';
import '../services/notification_push_service.dart';
import 'notification_day_groups.dart';
import 'notification_permission_sheet.dart';
import 'notification_row.dart';
import 'notification_states.dart';
import 'notifications_strings.dart';

/// How many weeks one load looks through, one call after the other and
/// stopping at the first with notifications, so a quiet stretch does not hide
/// the older inbox. The server keeps 90 days (about 13 weeks); one more week
/// covers the part-week at either end.
const _retentionWeeks = 14;

/// The oldest week the inbox reaches back to (100 years).
const _maxWeekOffset = 5200;

/// The member's notifications: one list under day headers.
class NotificationsScreen extends StatefulWidget {
  final JovxController controller;

  /// Null in the app; a test passes its own.
  final NotificationsRepository? repository;

  /// The member opened the inbox himself (the bell): when the phone does not
  /// let the app show notifications, he is offered to turn them on. False when
  /// a tapped push opened it, as he plainly has them on.
  final bool offerNotificationsPermission;

  /// Null in the app: the phone's own permission. A test passes its own.
  final NotificationPermissionGateway? permissions;

  const NotificationsScreen({
    super.key,
    required this.controller,
    this.repository,
    this.offerNotificationsPermission = false,
    this.permissions,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsRepository repository = widget.repository ?? NotificationsRepository();

  JovxNotificationsSnapshot? snapshot;
  bool loading = true;
  bool refreshing = false;
  bool markingAll = false;
  String busyId = '';
  String error = '';

  /// The week the loaded notifications reach back to; the server serves one
  /// week at a time, newest first.
  int weekOffset = 0;
  bool loadingMore = false;
  bool hasMore = false;

  /// Looking further back found nothing: there is nothing older to ask for.
  bool olderExhausted = false;
  String? nextBeforeDate;
  String? nextBeforeId;
  bool pushRefreshQueued = false;
  int _loadEpoch = 0;
  String? _identity;
  int _identityGeneration = -1;
  bool _sameIdentity(String? identity, int generation) => mounted &&
      widget.controller.sessions.memberGeneration == generation &&
      widget.controller.loggedIn && widget.controller.sessions.memberIdentity == identity;

  void _onAccountChanged() {
    final identity = widget.controller.sessions.memberIdentity;
    final generation = widget.controller.sessions.memberGeneration;
    if (!mounted || (_identity == identity && _identityGeneration == generation)) return;
    _identity = identity;
    _identityGeneration = generation;
    _loadEpoch++;
    setState(() { snapshot = null; error = ''; busyId = ''; markingAll = false; pushRefreshQueued = false;
      weekOffset = 0; loadingMore = false; hasMore = false; olderExhausted = false;
      nextBeforeDate = null; nextBeforeId = null; });
    unawaited(load());
  }

  @override
  void initState() {
    super.initState();
    _identity = widget.controller.sessions.memberIdentity;
    _identityGeneration = widget.controller.sessions.memberGeneration;
    widget.controller.addListener(_onAccountChanged);
    JovxNotificationPushService.instance.incomingRevision.addListener(_onIncomingPush);
    load();
    if (widget.offerNotificationsPermission && widget.controller.loggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_offerNotifications()));
    }
  }

  /// Once per opening of the inbox: the sheet over it when notifications are off.
  Future<void> _offerNotifications() async {
    final gateway = widget.permissions ?? const PushNotificationPermissionGateway();
    final allowed = await gateway.isAllowed();
    // Null: push is off or unsupported here, so there is nothing to turn on.
    if (allowed != false || !mounted || !widget.controller.loggedIn) return;
    await showNotificationPermissionSheet(context, gateway);
  }

  @override
  void dispose() {
    JovxNotificationPushService.instance.incomingRevision.removeListener(_onIncomingPush);
    widget.controller.removeListener(_onAccountChanged);
    _loadEpoch++;
    super.dispose();
  }

  void _onIncomingPush() {
    if (!mounted) return;
    if (loading || refreshing || loadingMore) {
      pushRefreshQueued = true;
      return;
    }
    load(refresh: true, merge: true);
  }

  /// Loads the inbox. By default and with [refresh] it starts from the newest
  /// week; with [append] it continues the list: the next page of the week, or,
  /// with [older], the week before the last one loaded. With [merge] (a push
  /// arrived) the newest week is folded into what is already loaded, by id, so
  /// the older weeks stay.
  Future<void> load({bool refresh = false, bool append = false, bool older = false, bool merge = false}) async {
    final paging = append && !older;
    final merging = merge && snapshot != null;
    if (!mounted || (append && (loading || refreshing || loadingMore || (paging && !hasMore)))) return;
    final epoch = ++_loadEpoch;
    final identity = widget.controller.sessions.memberIdentity;
    final generation = widget.controller.sessions.memberGeneration;
    if (!widget.controller.loggedIn) {
      setState(() { snapshot = null; loading = false; refreshing = false; });
      return;
    }
    if (append) {
      loadingMore = true;
    } else if (refresh) {
      refreshing = true;
    } else {
      loading = true;
    }
    error = '';
    if (mounted) setState(() {});
    try {
      var offset = !append ? 0 : (older ? weekOffset + 1 : weekOffset);
      Future<JovxNotificationsSnapshot> fetch() => repository.load(weekOffset: offset,
        beforeDate: paging ? nextBeforeDate : null,
        beforeId: paging ? nextBeforeId : null).timeout(const Duration(seconds: 15));
      var result = await fetch();
      if (!_sameIdentity(identity, generation) || epoch != _loadEpoch) return;
      if (merging && !result.hasMore) {
        _mergeNewest(result);
        return;
      }
      if (!paging) {
        // An empty week says nothing about the weeks before it: look further back.
        for (var looked = 1; looked < _retentionWeeks &&
            result.rows.isEmpty && !result.hasMore && offset < _maxWeekOffset; looked++) {
          offset++;
          result = await fetch();
          if (!_sameIdentity(identity, generation) || epoch != _loadEpoch) return;
        }
        olderExhausted = result.rows.isEmpty && !result.hasMore;
      }
      final previous = snapshot;
      if (append && previous != null) {
        final merged = {for (final row in previous.rows) row.id: row};
        for (final row in result.rows) { merged[row.id] = row; }
        snapshot = JovxNotificationsSnapshot(unread: result.unread,
          rows: merged.values.toList());
      } else {
        snapshot = JovxNotificationsSnapshot(unread: result.unread,
          rows: result.rows);
      }
      weekOffset = offset;
      hasMore = result.hasMore;
      nextBeforeDate = result.nextBeforeDate;
      nextBeforeId = result.nextBeforeId;
    } on JovxApiException catch (e) {
      if (!_sameIdentity(identity, generation) || epoch != _loadEpoch) return;
      error = notificationsErrorText(e);
    } catch (_) {
      if (!_sameIdentity(identity, generation) || epoch != _loadEpoch) return;
      error = JovxNotificationsStrings.loadFailed;
    } finally {
      if (_sameIdentity(identity, generation) && epoch == _loadEpoch) {
      loading = false;
      refreshing = false;
      loadingMore = false;
      if (mounted) setState(() {});
      if (pushRefreshQueued && mounted) {
        pushRefreshQueued = false;
        load(refresh: true, merge: true);
      }
      }
    }
  }

  /// The newest week, folded into the loaded notifications by id (the server's
  /// version wins), newest first. The oldest end (paging cursor, week reached)
  /// is as it was.
  void _mergeNewest(JovxNotificationsSnapshot result) {
    final previous = snapshot!;
    final byId = {for (final row in previous.rows) row.id: row};
    for (final row in result.rows) { byId[row.id] = row; }
    final rows = byId.values.toList();
    final order = {for (var i = 0; i < rows.length; i++) rows[i].id: i};
    rows.sort((a, b) {
      final left = a.createdAt, right = b.createdAt;
      final byDate = left == null || right == null
          ? (left == null ? (right == null ? 0 : 1) : -1)
          : right.compareTo(left);
      return byDate != 0 ? byDate : order[a.id]!.compareTo(order[b.id]!);
    });
    snapshot = JovxNotificationsSnapshot(unread: result.unread, rows: rows);
  }

  void _loadMore() => unawaited(load(append: true, older: !hasMore));

  @override
  Widget build(BuildContext context) {
    final data = snapshot;
    final showReadAll = data != null && data.unread.total > 0;

    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(
        title: JovxShellStrings.notificationsTitle,
        actions: [
          if (showReadAll)
            TextButton(
              key: const Key('notifications-read-all'),
              onPressed: markingAll ? null : _markAllRead,
              style: TextButton.styleFrom(foregroundColor: JovxColors.evergreen),
              child: markingAll
                  ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text(JovxNotificationsStrings.readAll, style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          IconButton(
            key: const Key('notifications-refresh'),
            tooltip: JovxNotificationsStrings.refreshTooltip,
            color: JovxColors.evergreen,
            onPressed: refreshing || loading ? null : () => load(refresh: true),
            icon: refreshing
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: loading && data == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(onRefresh: () => load(refresh: true), child: _list(data)),
    );
  }

  Widget _list(JovxNotificationsSnapshot? data) {
    const physics = AlwaysScrollableScrollPhysics();
    final rows = data?.rows ?? const <JovxNotificationItem>[];
    if (rows.isEmpty) {
      return ListView(
        physics: physics,
        children: [
          if (error.isEmpty) const NotificationsEmpty()
          else if (data == null) NotificationsError(message: error, onRetry: load)
          else ...[
            NotificationsErrorLine(message: error, onRetry: () => load(refresh: true)),
            const NotificationsEmpty(),
          ],
        ],
      );
    }

    final now = DateTime.now();
    final entries = <Object>[
      for (final group in groupNotificationsByDay(rows, now)) ...[group.day, ...group.items],
    ];
    final canLoadMore = hasMore || !olderExhausted;
    final top = error.isEmpty ? 0 : 1;
    return ListView.builder(
      physics: physics,
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: top + entries.length + (canLoadMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (top == 1 && index == 0) {
          return NotificationsErrorLine(message: error, onRetry: () => load(refresh: true));
        }
        final at = index - top;
        if (at == entries.length) {
          return NotificationsLoadMore(
            loading: loadingMore,
            onPressed: loading || refreshing ? null : _loadMore,
          );
        }
        return switch (entries[at]) {
          final NotificationDay day => NotificationDayHeader(day: day),
          final JovxNotificationItem item => NotificationRow(
            key: ValueKey(item.id),
            item: item,
            now: now,
            busy: busyId == item.id,
            onTap: () => _open(item),
          ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }

  Future<void> _open(JovxNotificationItem item) async {
    if (busyId.isNotEmpty) return;
    final identity = widget.controller.sessions.memberIdentity;
    final generation = widget.controller.sessions.memberGeneration;
    setState(() => busyId = item.id);
    try {
      if (item.unread) {
        final count = await repository.markRead(item.id);
        if (!_sameIdentity(identity, generation)) return;
        _markLocalRead(item.id, count);
      }
      try {
        await repository.track(notificationId: item.id, eventType: 'opened');
        await repository.track(notificationId: item.id, eventType: 'clicked');
      } catch (_) {}
      if (!_sameIdentity(identity, generation)) return;
      final navigated = await openNotificationPayload(
        context,
        widget.controller,
        <String, dynamic>{
          'action_type': item.actionType.isNotEmpty ? item.actionType : item.route,
          'action_value': item.actionValue,
          'notification_id': item.id.startsWith('jovx:') ? item.id.substring(5) : '',
          'campaign_id': item.campaignId,
        },
      );
      if (navigated) {
        try {
          await repository.track(notificationId: item.id, eventType: 'destination_opened');
        } catch (_) {}
      }
    } on JovxApiException catch (e) {
      if (_sameIdentity(identity, generation)) {
        showJovxSnack(context, notificationsErrorText(e));
      }
    } finally {
      if (_sameIdentity(identity, generation)) { busyId = ''; setState(() {}); }
    }
  }

  void _markLocalRead(String id, JovxNotificationCount? count) {
    final current = snapshot;
    if (current == null) return;
    final now = DateTime.now();
    snapshot = JovxNotificationsSnapshot(
      unread: count ?? current.unread,
      rows: current.rows
          .map((item) => item.id == id ? item.copyWith(unread: false, readAt: now) : item)
          .toList(),
    );
    if (mounted) setState(() {});
  }

  Future<void> _markAllRead() async {
    if (markingAll) return;
    final identity = widget.controller.sessions.memberIdentity;
    final generation = widget.controller.sessions.memberGeneration;
    setState(() => markingAll = true);
    try {
      final count = await repository.markAllRead();
      if (!_sameIdentity(identity, generation)) return;
      final current = snapshot;
      if (current != null) {
        final now = DateTime.now();
        snapshot = JovxNotificationsSnapshot(
          unread: count,
              rows: current.rows.map((item) => item.copyWith(unread: false, readAt: item.readAt ?? now)).toList(),
        );
      }
    } on JovxApiException catch (e) {
      if (_sameIdentity(identity, generation)) {
        showJovxSnack(context, notificationsErrorText(e));
      }
    } finally {
      if (_sameIdentity(identity, generation)) { markingAll = false; setState(() {}); }
    }
  }
}
