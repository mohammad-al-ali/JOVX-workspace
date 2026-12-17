import '../../../core/widgets/order_week_selector.dart';
import '../../../core/localization/jovx_shell_strings.dart';
import '../../../core/widgets/holder_only_sheet.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import 'dart:async';
import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_models.dart';
import '../services/notification_push_service.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/widgets/jovx_snack.dart';

class NotificationsScreen extends StatefulWidget {
  final JovxController controller;

  const NotificationsScreen({super.key, required this.controller});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationsRepository repository = NotificationsRepository();

  JovxNotificationsSnapshot? snapshot;
  bool loading = true;
  bool refreshing = false;
  bool markingAll = false;
  String busyId = '';
  String error = '';
  String filter = 'all';
  int weekOffset = 0;
  bool loadingMore = false;
  bool hasMore = false;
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
      weekOffset = 0; loadingMore = false; hasMore = false; nextBeforeDate = null; nextBeforeId = null; });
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
    load(refresh: true);
  }

  Future<void> load({bool refresh = false, bool append = false}) async {
    if (!mounted || (append && (loading || refreshing || loadingMore || !hasMore))) return;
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
      final result = await repository.load(weekOffset: weekOffset,
        beforeDate: append ? nextBeforeDate : null,
        beforeId: append ? nextBeforeId : null).timeout(const Duration(seconds: 15));
      if (!_sameIdentity(identity, generation) || epoch != _loadEpoch) return;
      final previous = snapshot;
      if (append && previous != null) {
        final merged = {for (final row in previous.rows) row.id: row};
        for (final row in result.rows) { merged[row.id] = row; }
        snapshot = JovxNotificationsSnapshot(unread: result.unread,
          preferences: result.preferences ?? previous.preferences, rows: merged.values.toList());
      } else {
        snapshot = JovxNotificationsSnapshot(unread: result.unread,
          preferences: result.preferences ?? previous?.preferences, rows: result.rows);
      }
      hasMore = result.hasMore;
      nextBeforeDate = result.nextBeforeDate;
      nextBeforeId = result.nextBeforeId;
    } on JovxApiException catch (e) {
      if (!_sameIdentity(identity, generation) || epoch != _loadEpoch) return;
      error = notificationsErrorText(e);
    } catch (_) {
      if (!_sameIdentity(identity, generation) || epoch != _loadEpoch) return;
      error = 'تعذر تحميل الإشعارات حالياً.';
    } finally {
      if (_sameIdentity(identity, generation) && epoch == _loadEpoch) {
      loading = false;
      refreshing = false;
      loadingMore = false;
      if (mounted) setState(() {});
      if (pushRefreshQueued && mounted) {
        pushRefreshQueued = false;
        load(refresh: true);
      }
      }
    }
  }

  void _changeWeek(int offset) {
    setState(() {
      weekOffset = offset;
      snapshot = null;
      hasMore = false;
      nextBeforeDate = null;
      nextBeforeId = null;
      filter = 'all';
    });
    unawaited(load());
  }

  List<JovxNotificationItem> get filteredRows {
    final rows = snapshot?.rows ?? const <JovxNotificationItem>[];
    if (filter == 'all') return rows;
    if (filter == 'offers') {
      return rows.where((e) => e.category == 'offers' || e.category == 'partners').toList();
    }
    if (filter == 'prizes') return rows.where((e) => e.category == 'prizes').toList();
    if (filter == 'account') {
      const account = {'membership', 'savings', 'account', 'orders', 'support'};
      return rows.where((e) => account.contains(e.category)).toList();
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final data = snapshot;
    final rows = filteredRows;
    final allRows = data?.rows ?? const <JovxNotificationItem>[];

    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(
        title: JovxShellStrings.notificationsTitle,
        actions: [
          // The preferences are the card holder's: a family member sees the
          // icon locked and a tap opens the holder-only sheet.
          IconButton.filledTonal(
            key: const Key('notifications-preferences'),
            tooltip: 'تفضيلات الإشعارات',
            onPressed: widget.controller.isFamilyAccount
                ? () => unawaited(showHolderOnlySheet(context))
                : data?.preferences == null
                ? null
                : _showPreferences,
            icon: Icon(
              widget.controller.isFamilyAccount
                  ? Icons.lock_outline_rounded
                  : Icons.tune_rounded,
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            tooltip: 'تحديث',
            onPressed: refreshing ? null : () => load(refresh: true),
            icon: refreshing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: loading && data == null
          ? _loadingView()
          : RefreshIndicator(
              onRefresh: () => load(refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                children: [
                  if (data != null) _summary(data.unread),
                  if (data != null) const SizedBox(height: 12),
                  OrderWeekSelector(offset: weekOffset,
                    busy: loading || refreshing || loadingMore || markingAll || busyId.isNotEmpty,
                    showActiveOrdersHint: false, onChanged: _changeWeek),
                  if (data != null) _filters(allRows),
                  if (data != null) const SizedBox(height: 16),
                  if (error.isNotEmpty) ...[
                    _errorCard(),
                    const SizedBox(height: 14),
                  ],
                  if (data != null) ...[
                    _listHeader(rows.length),
                    const SizedBox(height: 10),
                  ],
                  if (data == null && error.isEmpty)
                    _emptyCard()
                  else if (data != null && rows.isEmpty)
                    _emptyCard()
                  else if (data != null)
                    ...rows.map(_notificationCard),
                  if (data != null && hasMore)
                    TextButton.icon(
                      onPressed: loadingMore || refreshing || loading ? null : () => load(append: true),
                      icon: loadingMore ? const SizedBox.square(dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.expand_more_rounded),
                      label: const Text('عرض المزيد من هذا الأسبوع'),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _loadingView() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      children: [
        Container(
          height: 174,
          decoration: BoxDecoration(
            color: JovxColors.mintSoft,
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: List.generate(
            4,
            (index) => Expanded(
              child: Container(
                height: 40,
                margin: EdgeInsetsDirectional.only(end: index == 3 ? 0 : 7),
                decoration: BoxDecoration(
                  color: JovxColors.white,
                  borderRadius: BorderRadius.circular(JovxRadii.pill),
                  border: Border.all(color: JovxColors.lightGray),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        ...List.generate(
          4,
          (index) => Container(
            height: 94,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: JovxColors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: JovxColors.lightGray),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summary(JovxNotificationCount count) {
    final hasUnread = count.total > 0;
    return JovxBrandPanel(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: JovxColors.warmSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasUnread
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: JovxColors.evergreen,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasUnread
                          ? 'لديك ${count.total} إشعار جديد'
                          : 'أنت مطّلع على كل جديد',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasUnread
                          ? 'غير مقروءة في جميع الأسابيع.'
                          : 'لا يوجد شيء يحتاج انتباهك الآن.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .78),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasUnread) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: markingAll ? null : _markAllRead,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: .12),
                    disabledForegroundColor:
                        Colors.white.withValues(alpha: .55),
                    shape: const StadiumBorder(),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  ),
                  child: markingAll
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'قراءة كل الأسابيع',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _summaryMetric('JOVX', count.jovx)),
              const SizedBox(width: 7),
              Expanded(child: _summaryMetric('جوائز', count.rewards)),
              const SizedBox(width: 7),
              Expanded(child: _summaryMetric('متجر', count.store)),
              const SizedBox(width: 7),
              Expanded(child: _summaryMetric('دعم', count.support)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryMetric(String label, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
      ),
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .72),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(List<JovxNotificationItem> allRows) {
    final offersCount = allRows
        .where((e) => e.category == 'offers' || e.category == 'partners')
        .length;
    final prizesCount =
        allRows.where((e) => e.category == 'prizes').length;
    const accountCategories = {
      'membership',
      'savings',
      'account',
      'orders',
      'support',
    };
    final accountCount =
        allRows.where((e) => accountCategories.contains(e.category)).length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _filterPill('all', 'الكل', allRows.length),
          const SizedBox(width: 8),
          _filterPill('offers', 'العروض', offersCount),
          const SizedBox(width: 8),
          _filterPill('prizes', 'الجوائز', prizesCount),
          const SizedBox(width: 8),
          _filterPill('account', 'حسابي', accountCount),
        ],
      ),
    );
  }

  Widget _filterPill(String key, String label, int count) {
    final selected = filter == key;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => filter = key),
      side: BorderSide(
        color: selected ? JovxColors.warmAccent : JovxColors.lightGray,
      ),
      backgroundColor: JovxColors.white,
      selectedColor: JovxColors.warmSoft,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      shape: const StadiumBorder(),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: selected ? JovxColors.evergreen : JovxColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            constraints: const BoxConstraints(minWidth: 22),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: selected
                  ? JovxColors.evergreen.withValues(alpha: .09)
                  : JovxColors.mintSoft,
              borderRadius: BorderRadius.circular(JovxRadii.pill),
            ),
            alignment: Alignment.center,
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: JovxColors.evergreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _listHeader(int count) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'آخر الإشعارات',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: JovxColors.ink,
            ),
          ),
        ),
        Text(
          '$count إشعار',
          style: const TextStyle(
            color: JovxColors.gray,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _errorCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: JovxColors.error.withValues(alpha: .055),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: JovxColors.error.withValues(alpha: .16),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: JovxColors.error.withValues(alpha: .10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                color: JovxColors.error,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'تعذر تحديث الإشعارات',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: JovxColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    error,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: JovxColors.gray,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'إعادة المحاولة',
              onPressed: load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      );

  Widget _emptyCard() => Container(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 30),
        decoration: BoxDecoration(
          color: JovxColors.white,
          borderRadius: BorderRadius.circular(JovxRadii.xl),
          border: Border.all(color: JovxColors.lightGray),
        ),
        child: Column(
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(
                color: JovxColors.mintSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 34,
                color: JovxColors.emerald,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              filter == 'all'
                  ? 'لا توجد إشعارات هذا الأسبوع'
                  : 'لا توجد إشعارات ضمن هذا القسم',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: JovxColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'العروض والجوائز وتنبيهات الطلبات والحساب ستظهر هنا فور وصولها.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: JovxColors.gray,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
        ),
      );

  Widget _notificationCard(JovxNotificationItem item) {
    final busy = busyId == item.id;
    final accent = _categoryColor(item.category);
    final important = item.priority == 'high' || item.priority == 'critical';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: item.unread
            ? JovxColors.mintSoft.withValues(alpha: .72)
            : JovxColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: item.unread
              ? JovxColors.emerald.withValues(alpha: .25)
              : JovxColors.lightGray,
        ),
        boxShadow: item.unread ? JovxShadows.softLift : null,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: busy ? null : () => _open(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _visual(item, accent),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _categoryPill(item.category, accent),
                        const SizedBox(width: 7),
                        if (item.createdAt != null)
                          Expanded(
                            child: Text(
                              _relative(item.createdAt!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: JovxColors.gray,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        if (item.unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: JovxColors.emerald,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: JovxColors.ink,
                        fontSize: 15.5,
                        fontWeight:
                            item.unread ? FontWeight.w700 : FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    if (item.body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: JovxColors.gray,
                          fontSize: 12.8,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (important) ...[
                      const SizedBox(height: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: JovxColors.warmSoft,
                          borderRadius: BorderRadius.circular(JovxRadii.pill),
                        ),
                        child: const Text(
                          'مهم',
                          style: TextStyle(
                            color: JovxColors.evergreen,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 28),
                child: busy
                    ? const SizedBox.square(
                        dimension: 19,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.chevron_left_rounded,
                        color: JovxColors.gray,
                        size: 22,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryPill(String category, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Text(
        _categoryLabel(category),
        style: TextStyle(
          color: accent,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _visual(JovxNotificationItem item, Color accent) {
    if (item.imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: JovxCachedNetworkImage(
          url: item.imageUrl,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          cacheWidth: 104,
          cacheHeight: 104,
          networkWidth: 160,
          errorBuilder: () => _iconTile(item, accent),
        ),
      );
    }
    return _iconTile(item, accent);
  }

  Widget _iconTile(JovxNotificationItem item, Color accent) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(_icon(item), color: accent, size: 25),
    );
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'prizes':
      case 'membership':
        return JovxColors.warning;
      case 'orders':
        return JovxColors.info;
      case 'support':
        return JovxColors.warning;
      case 'account':
        return JovxColors.gray;
      case 'savings':
        return JovxColors.success;
      case 'offers':
      case 'partners':
      case 'store':
      default:
        return JovxColors.emerald;
    }
  }

  IconData _icon(JovxNotificationItem item) {
    switch (item.category) {
      case 'support':
        return Icons.support_agent_rounded;
      case 'prizes':
        return Icons.emoji_events_outlined;
      case 'offers':
        return Icons.local_offer_outlined;
      case 'partners':
        return Icons.storefront_outlined;
      case 'membership':
        return Icons.workspace_premium_outlined;
      case 'savings':
        return Icons.account_balance_wallet_outlined;
      case 'orders':
        return Icons.receipt_long_outlined;
      case 'account':
        return Icons.person_outline_rounded;
      case 'store':
        return Icons.shopping_bag_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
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
      if (_sameIdentity(identity, generation)) await load(refresh: true);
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
      preferences: current.preferences,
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
          preferences: current.preferences,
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

  Future<void> _showPreferences() async {
    final identity = widget.controller.sessions.memberIdentity;
    final generation = widget.controller.sessions.memberGeneration;
    final current = snapshot;
    final stored = current?.preferences;
    if (current == null || stored == null) return;
    var prefs = stored;

    final saved = await showModalBottomSheet<JovxNotificationPreferences>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: JovxColors.softWhite,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          Widget settingTile({
            required IconData icon,
            required String title,
            required bool value,
            required ValueChanged<bool> changed,
            String? subtitle,
          }) {
            return SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              secondary: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: JovxColors.mintSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: JovxColors.emerald, size: 21),
              ),
              title: Text(
                title,
                style: const TextStyle(
                  color: JovxColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: subtitle == null
                  ? null
                  : Text(
                      subtitle,
                      style: const TextStyle(
                        color: JovxColors.gray,
                        fontSize: 12,
                      ),
                    ),
              value: value,
              onChanged: (v) {
                changed(v);
                setSheetState(() {});
              },
            );
          }

          Widget settingsGroup(List<Widget> children) {
            return Container(
              decoration: BoxDecoration(
                color: JovxColors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: JovxColors.lightGray),
              ),
              child: Column(children: children),
            );
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'تفضيلات الإشعارات',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: JovxColors.ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'اختر ما يستحق تنبيهك. تنبيهات العضوية والأمان الأساسية تبقى مفعّلة.',
                    style: TextStyle(
                      color: JovxColors.gray,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  if (jovxFirebaseEnabled) ...[
                    const SizedBox(height: 16),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final ok = await JovxNotificationPushService.instance
                            .requestPermissionAndRegister();
                        // Null: allowed, still registering in the background.
                        if (!context.mounted || ok == null) return;
                        showJovxSnack(context, ok
                                  ? 'تم تفعيل إشعارات الهاتف.'
                                  : 'لم يتم منح إذن الإشعارات.');
                      },
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: const Text('تفعيل إشعارات الهاتف'),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const Text(
                    'المحتوى',
                    style: TextStyle(
                      color: JovxColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  settingsGroup([
                    settingTile(
                      icon: Icons.local_offer_outlined,
                      title: 'العروض والخصومات',
                      value: prefs.offers,
                      changed: (v) => prefs = prefs.copyWith(offers: v),
                    ),
                    const Divider(height: 1, indent: 14, endIndent: 14),
                    settingTile(
                      icon: Icons.storefront_outlined,
                      title: 'الشركاء الجدد',
                      value: prefs.partners,
                      changed: (v) => prefs = prefs.copyWith(partners: v),
                    ),
                    const Divider(height: 1, indent: 14, endIndent: 14),
                    settingTile(
                      icon: Icons.emoji_events_outlined,
                      title: 'الجوائز والسحوبات',
                      value: prefs.prizes,
                      changed: (v) => prefs = prefs.copyWith(prizes: v),
                    ),
                    const Divider(height: 1, indent: 14, endIndent: 14),
                    settingTile(
                      icon: Icons.shopping_bag_outlined,
                      title: 'المتجر',
                      value: prefs.store,
                      changed: (v) => prefs = prefs.copyWith(store: v),
                    ),
                    const Divider(height: 1, indent: 14, endIndent: 14),
                    settingTile(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'التوفير',
                      value: prefs.savings,
                      changed: (v) => prefs = prefs.copyWith(savings: v),
                    ),
                    const Divider(height: 1, indent: 14, endIndent: 14),
                    settingTile(
                      icon: Icons.receipt_long_outlined,
                      title: 'الطلبات',
                      value: prefs.orders,
                      changed: (v) => prefs = prefs.copyWith(orders: v),
                    ),
                    const Divider(height: 1, indent: 14, endIndent: 14),
                    settingTile(
                      icon: Icons.support_agent_rounded,
                      title: 'الدعم',
                      value: prefs.support,
                      changed: (v) => prefs = prefs.copyWith(support: v),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  const Text(
                    'الهدوء',
                    style: TextStyle(
                      color: JovxColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  settingsGroup([
                    settingTile(
                      icon: Icons.bedtime_outlined,
                      title: 'ساعات الهدوء',
                      subtitle: 'من ${prefs.quietStart} إلى ${prefs.quietEnd}',
                      value: prefs.quietHoursEnabled,
                      changed: (v) =>
                          prefs = prefs.copyWith(quietHoursEnabled: v),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, prefs),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: const Text(
                      'حفظ التفضيلات',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (saved == null || !_sameIdentity(identity, generation)) return;
    try {
      final next = await repository.savePreferences(saved);
      if (!_sameIdentity(identity, generation)) return;
      setState(() {
        snapshot = JovxNotificationsSnapshot(
          unread: snapshot?.unread ?? current.unread,
          rows: snapshot?.rows ?? current.rows,
          preferences: next,
        );
      });
    } on JovxApiException catch (e) {
      if (_sameIdentity(identity, generation)) {
        showJovxSnack(context, notificationsErrorText(e));
      }
    }
  }

}

String _categoryLabel(String category) {
  switch (category) {
    case 'offers': return 'العروض';
    case 'partners': return 'الشركاء';
    case 'prizes': return 'الجوائز';
    case 'store': return 'المتجر';
    case 'membership': return 'العضوية';
    case 'savings': return 'توفيرك';
    case 'support': return 'الدعم';
    case 'orders': return 'الطلبات';
    case 'account': return 'حسابك';
    default: return 'JOVX';
  }
}

String _relative(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inHours < 1) return 'منذ ${diff.inMinutes} د';
  if (diff.inDays < 1) return 'منذ ${diff.inHours} س';
  if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
