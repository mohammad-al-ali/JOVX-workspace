import '../../../core/localization/jovx_l10n.dart';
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

/// The account's notifications: one list under day headers. The member's inbox, and with
/// [partner] the partner's (own session, no member controller): one page for both.
class NotificationsScreen extends StatefulWidget {
  /// The member's controller; null for the partner's inbox.
  final JovxController? controller;

  /// The partner's inbox: the partner's session and client, a back button, and a tapped
  /// notification opens its text (a partner has no destination page to go to).
  final bool partner;

  /// Told the unread total whenever it is known, so a bell outside can show it.
  final ValueChanged<int>? onUnread;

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
    this.controller,
    this.partner = false,
    this.onUnread,
    this.repository,
    this.offerNotificationsPermission = false,
    this.permissions,
  }) : assert(partner || controller != null, 'the member inbox needs the member controller');

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsRepository repository = widget.repository ?? NotificationsRepository(partner: widget.partner);

  JovxNotificationsSnapshot? snapshot;
  bool loading = true;
  bool refreshing = false;
  bool markingAll = false;
  String busyId = '';
  String error = '';

  bool loadingMore = false;

  /// How many notifications the server has given so far: where the next page
  /// starts. New notices push the older ones down, so a page can repeat a few
  /// rows; they are merged by id.
  int fetched = 0;

  /// The last page was short: there is nothing older to ask for.
  bool exhausted = false;
  bool pushRefreshQueued = false;
  int _loadEpoch = 0;
  String? _identity;
  int _identityGeneration = -1;

  /// The partner's inbox has no member identity to follow: one session for the page's life.
  String? get _memberIdentity => widget.partner ? null : widget.controller!.sessions.memberIdentity;
  int get _memberGeneration => widget.partner ? 0 : widget.controller!.sessions.memberGeneration;
  bool get _loggedIn => widget.partner || widget.controller!.loggedIn;

  bool _sameIdentity(String? identity, int generation) =>
      mounted && _memberGeneration == generation && _loggedIn && _memberIdentity == identity;

  void _reportUnread() {
    final total = snapshot?.unread.total;
    if (total != null) widget.onUnread?.call(total);
  }

  void _onAccountChanged() {
    final identity = _memberIdentity;
    final generation = _memberGeneration;
    if (!mounted || (_identity == identity && _identityGeneration == generation)) return;
    _identity = identity;
    _identityGeneration = generation;
    _loadEpoch++;
    setState(() { snapshot = null; error = ''; busyId = ''; markingAll = false; pushRefreshQueued = false;
      loadingMore = false; fetched = 0; exhausted = false; });
    unawaited(load());
  }

  @override
  void initState() {
    super.initState();
    _identity = _memberIdentity;
    _identityGeneration = _memberGeneration;
    widget.controller?.addListener(_onAccountChanged);
    JovxNotificationPushService.instance.incomingRevision.addListener(_onIncomingPush);
    load();
    if (widget.offerNotificationsPermission && _loggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_offerNotifications()));
    }
  }

  /// Once per opening of the inbox: the sheet over it when notifications are off.
  Future<void> _offerNotifications() async {
    final gateway = widget.permissions ?? const PushNotificationPermissionGateway();
    final allowed = await gateway.isAllowed();
    // Null: push is off or unsupported here, so there is nothing to turn on.
    if (allowed != false || !mounted || !_loggedIn) return;
    await showNotificationPermissionSheet(context, gateway);
  }

  @override
  void dispose() {
    JovxNotificationPushService.instance.incomingRevision.removeListener(_onIncomingPush);
    widget.controller?.removeListener(_onAccountChanged);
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

  /// Loads the inbox from the newest notification. With [append] it continues
  /// the list with the next page. With [merge] (a push arrived) the newest page
  /// is folded into what is already loaded, by id, so the older ones stay.
  Future<void> load({bool refresh = false, bool append = false, bool merge = false}) async {
    if (!mounted || (append && (loading || refreshing || loadingMore || exhausted))) return;
    final epoch = ++_loadEpoch;
    final identity = _memberIdentity;
    final generation = _memberGeneration;
    if (!_loggedIn) {
      setState(() { snapshot = null; loading = false; refreshing = false; });
      return;
    }
    final merging = merge && snapshot != null;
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
      final result = await repository
          .load(offset: append ? fetched : 0, limit: NotificationsRepository.pageSize)
          .timeout(const Duration(seconds: 15));
      if (!_sameIdentity(identity, generation) || epoch != _loadEpoch) return;
      final previous = snapshot;
      if (previous != null && (append || merging)) {
        final known = {for (final row in previous.rows) row.id};
        final added = result.rows.where((row) => !known.contains(row.id)).length;
        // A whole page of notices all newer than the loaded ones leaves a gap
        // between them: start again from the newest.
        final gap = merging && !append && added == result.rows.length &&
            result.rows.length >= NotificationsRepository.pageSize;
        if (!gap) {
          snapshot = JovxNotificationsSnapshot(
            unread: result.unread,
            rows: _mergeRows(previous.rows, result.rows),
          );
          if (append) {
            fetched += result.rows.length;
            exhausted = result.rows.length < NotificationsRepository.pageSize;
          } else {
            // Newer notices shifted the older ones down by as many.
            fetched += added;
          }
          return;
        }
      }
      snapshot = JovxNotificationsSnapshot(unread: result.unread, rows: result.rows);
      fetched = result.rows.length;
      exhausted = result.rows.length < NotificationsRepository.pageSize;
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
      _reportUnread();
      if (mounted) setState(() {});
      if (pushRefreshQueued && mounted) {
        pushRefreshQueued = false;
        load(refresh: true, merge: true);
      }
      }
    }
  }

  /// [loaded] and [incoming] by id (the server's version wins), newest first.
  List<JovxNotificationItem> _mergeRows(List<JovxNotificationItem> loaded, List<JovxNotificationItem> incoming) {
    final byId = {for (final row in loaded) row.id: row};
    for (final row in incoming) { byId[row.id] = row; }
    final rows = byId.values.toList();
    final order = {for (var i = 0; i < rows.length; i++) rows[i].id: i};
    rows.sort((a, b) {
      final left = a.createdAt, right = b.createdAt;
      final byDate = left == null || right == null
          ? (left == null ? (right == null ? 0 : 1) : -1)
          : right.compareTo(left);
      return byDate != 0 ? byDate : order[a.id]!.compareTo(order[b.id]!);
    });
    return rows;
  }

  void _loadMore() => unawaited(load(append: true));

  @override
  Widget build(BuildContext context) {
    final data = snapshot;
    final showReadAll = data != null && data.unread.total > 0;

    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(
        title: JovxShellStrings.notificationsTitle,
        showBack: widget.partner ? true : null,
        actions: [
          if (showReadAll)
            TextButton(
              key: const Key('notifications-read-all'),
              onPressed: markingAll ? null : _markAllRead,
              style: TextButton.styleFrom(foregroundColor: JovxColors.evergreen),
              child: markingAll
                  ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(JovxNotificationsStrings.readAll, style: TextStyle(fontWeight: FontWeight.w600)),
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
    final canLoadMore = !exhausted;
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
    final identity = _memberIdentity;
    final generation = _memberGeneration;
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
      if (widget.partner) {
        // The row stops spinning while the text is open.
        setState(() => busyId = '');
        await showDialog<void>(
          context: context,
          builder: (ctx) => Directionality(
            textDirection: jovxTextDirection,
            child: AlertDialog(
              title: Text(item.title),
              content: SingleChildScrollView(child: Text(item.body)),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(JovxNotificationsStrings.close))],
            ),
          ),
        );
        return;
      }
      final navigated = await openNotificationPayload(
        context,
        widget.controller!,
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
    _reportUnread();
    if (mounted) setState(() {});
  }

  Future<void> _markAllRead() async {
    if (markingAll) return;
    final identity = _memberIdentity;
    final generation = _memberGeneration;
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
      _reportUnread();
    } on JovxApiException catch (e) {
      if (_sameIdentity(identity, generation)) {
        showJovxSnack(context, notificationsErrorText(e));
      }
    } finally {
      if (_sameIdentity(identity, generation)) { markingAll = false; setState(() {}); }
    }
  }
}
