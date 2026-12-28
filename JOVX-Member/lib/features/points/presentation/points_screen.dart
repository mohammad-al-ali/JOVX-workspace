import '../../../core/utils/jovx_week.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/storage/session_store.dart';
import 'package:flutter/material.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/design/jovx_radius.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import '../data/points_repository.dart';
import '../data/points_spring_mapper.dart';
import '../domain/points_models.dart';
import '../../get_card/domain/get_card_contact.dart';
import '../../get_card/presentation/get_card_sheet.dart' show OpenWhatsApp;
import '../../ads/domain/sponsored_ads.dart';
import '../../ads/presentation/points_ad_slot.dart';
import 'points_balance_header.dart';
import 'points_view_state.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_points_store_strings.dart';
import '../../points_store/presentation/my_reservations_screen.dart';
import '../../points_store/presentation/points_store_screen.dart';
import '../../../core/localization/jovx_l10n.dart';

class PointsScreen extends StatefulWidget {
  final JovxController? controller;
  final PointsRepository? repository;
  final bool historyOnly;

  /// Data sources of the banner under the balance; the real ones when null.
  final SponsoredAdsRepository? adsRepository;
  final CardContactRepository? cardContact;
  final OpenWhatsApp? openWhatsApp;

  const PointsScreen({
    super.key,
    this.controller,
    this.repository,
    this.historyOnly = false,
    this.adsRepository,
    this.cardContact,
    this.openWhatsApp,
  });

  @override
  State<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends State<PointsScreen>
    with WidgetsBindingObserver {
  late final PointsRepository repository =
      widget.repository ?? PointsRepository();
  int _loadGeneration = 0;
  int _accountGeneration = 0;
  bool _requestRunning = false;
  bool _historyOpened = false;
  ModalRoute<dynamic>? _historyRoute;

  void _accountChanged() {
    _accountGeneration++;
    final historyRoute = _historyRoute;
    _historyRoute = null;
    if (historyRoute != null && historyRoute.isActive && mounted) {
      Navigator.of(context).removeRoute(historyRoute);
    }
    _loadGeneration++;
    _requestRunning = false;
    snapshot = null;
    missions = const [];
    if (mounted) load();
  }

  PointsSnapshot? snapshot;
  List<PointsMission> missions = const [];
  bool loading = true;
  bool refreshing = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    snapshot = _familyView ? null : repository.cachedSnapshot;
    SessionManager.instance.addMemberIdentityListener(_accountChanged);
    load();
  }

  @override
  void dispose() {
    SessionManager.instance.removeMemberIdentityListener(_accountChanged);
    WidgetsBinding.instance.removeObserver(this);
    _loadGeneration++;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load(refresh: true);
  }

  /// A family member sees the holder's balance and nothing else: no ledger,
  /// no sources, no «my points» wording.
  bool get _familyView => widget.controller?.isFamilyAccount == true;

  /// The family member's page: his own points, read with his profile. No wallet or ledger request is made,
  /// so the holder's balance never reaches this screen.
  Future<PointsSnapshot> _ownPointsSnapshot() async {
    final controller = widget.controller!;
    await controller.refreshMember();
    return PointsSnapshot.fromJson(
      pointsSnapshotJson(balance: spring.Balance(balance: controller.pointsBalance, frozen: false), page: const [], offset: 0),
    );
  }

  PointsViewState _view(PointsSnapshot data) =>
      PointsViewState(data, fresh: !refreshing && error.isEmpty);

  /// Refreshes the member asked for; the banner loads again with each.
  int _refreshes = 0;

  Future<void> load({bool refresh = false}) async {
    if (_requestRunning) return;
    _requestRunning = true;
    if (refresh) _refreshes++;
    final generation = ++_loadGeneration;
    loading = snapshot == null;
    refreshing = true;

    error = '';
    if (mounted) setState(() {});

    try {
      final result = _familyView ? await _ownPointsSnapshot() : await repository.load();
      if (!mounted || generation != _loadGeneration) return;
      snapshot = result;
      final balance = snapshot?.balance;
      if (balance != null && !_familyView)
        widget.controller?.acceptAuthoritativePointsBalance(balance);
      missions = const [];
    } on JovxApiException catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      error = pointsErrorText(e);
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      error = jovxL10n.pointsLoadFailed;
    } finally {
      if (generation == _loadGeneration) _requestRunning = false;
      if (mounted && generation == _loadGeneration) {
        loading = false;
        refreshing = false;
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = snapshot;
    if (widget.historyOnly && !_familyView) {
      if (data != null && !refreshing && !_historyOpened) {
        _historyOpened = true;
        final accountGeneration = _accountGeneration;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted || accountGeneration != _accountGeneration) {
            _historyOpened = false;
            return;
          }
          await _openFullHistory(data);
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop();
          }
        });
      }
      return Scaffold(
        appBar: JovxMemberBar(title: jovxL10n.pointsHistoryTitle),
        body: Center(
          child: error.isNotEmpty
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error),
                    TextButton(
                      onPressed: () => load(refresh: true),
                      child: Text(jovxL10n.commonRetry),
                    ),
                  ],
                )
              : _historyOpened
              ? const SizedBox.shrink()
              : const CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: JovxMemberBar(
        title: JovxPointsStoreStrings.pointsPageTitle,
        actions: [
          if (!_familyView) ...[
            IconButton(
              key: const Key('points-history-action'),
              tooltip: jovxL10n.pointsWeeklyHistory,
              onPressed: data == null ? null : () => _openFullHistory(data),
              icon: const Icon(Icons.history_rounded),
            ),
            IconButton(
              tooltip: jovxL10n.pointsDetails,
              onPressed: data == null ? null : () => _openPointsDetails(data),
              icon: const Icon(Icons.info_outline_rounded),
            ),
          ],
          IconButton(
            tooltip: jovxL10n.commonRefresh,
            onPressed: refreshing ? null : () => load(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Padding(
              padding: EdgeInsets.all(JovxSpacing.md),
              child: Column(
                children: [
                  JovxSkeletonBar(height: 170, radius: 26),
                  SizedBox(height: 14),
                  JovxSkeletonBar(height: 72, radius: 20),
                  SizedBox(height: 10),
                  JovxSkeletonBar(height: 150, radius: 22),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => load(refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  if (refreshing) const LinearProgressIndicator(),
                  if (error.isNotEmpty) ...[
                    _errorCard(),
                    const SizedBox(height: 12),
                  ],
                  if (data != null) ...[
                    _pointsHero(data),
                    if (widget.controller?.loggedIn == true)
                      PointsAdSlot(
                        familyMember: _familyView,
                        controller: widget.controller,
                        refreshes: _refreshes,
                        repository: widget.adsRepository,
                        cardContact: widget.cardContact,
                        openWhatsApp: widget.openWhatsApp,
                      ),
                    if (widget.controller != null) _pointsStoreEntries(widget.controller!),
                  ],
                ],
              ),
            ),
    );
  }

  /// The way into the points store, and into «حجوزاتي» for the card holder.
  Widget _pointsStoreEntries(JovxController controller) {
    Widget row(Key key, IconData icon, String title, String subtitle, Widget Function() page) => Card(
          margin: const EdgeInsets.only(top: 10),
          child: ListTile(
            key: key,
            leading: Icon(icon, color: JovxColors.evergreen),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right, color: JovxColors.emerald),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page())),
          ),
        );
    return Column(
      children: [
        row(
          const Key('points-open-store'),
          Icons.card_giftcard_rounded,
          JovxPointsStoreStrings.title,
          JovxPointsStoreStrings.entrySubtitle,
          () => PointsStoreScreen(controller: controller),
        ),
        if (!_familyView)
          row(
            const Key('points-open-reservations'),
            Icons.inventory_2_outlined,
            JovxPointsStoreStrings.myReservations,
            JovxPointsStoreStrings.myReservationsSubtitle,
            () => const MyReservationsScreen(),
          ),
      ],
    );
  }

  Widget _pointsHero(PointsSnapshot data) {
    return PointsBalanceHeader(
      title: _familyView
          ? JovxPointsStoreStrings.pointsPageTitle
          : JovxPointsStoreStrings.pointsPageHeadline,
      label: jovxL10n.homeMyPointsBalance,
      balance: _number(data.balance),
      note: _familyView ? JovxFamilyStrings.pointsGoToHolder : null,
      valueLine: !_familyView && data.balanceValueSyp > 0
          ? jovxL10n.pointsBalanceValue(_isolate(_money(data.balanceValueSyp)))
          : null,
    );
  }

  Widget _earningRule(PointsSnapshot data) {
    final view = _view(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _statusLine(
          view.earningLabel,
          view.storeEarning || view.partnerEarning,
          key: const Key('points-earning-state'),
        ),
      ],
    );
  }

  Widget _statusLine(String label, bool active, {Key? key}) {
    return Row(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          active
              ? Icons.check_circle_outline_rounded
              : Icons.info_outline_rounded,
          size: 18,
          color: active ? JovxColors.evergreen : JovxColors.gray,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: JovxColors.evergreen,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _redemptionState(PointsSnapshot data) {
    return Text(
      jovxL10n.pointsEarningExplanation,
      style: TextStyle(color: JovxColors.gray, height: 1.5),
    );
  }

  Widget _sourceSummary(PointsSnapshot data) {
    double earnedFor(Set<String> sources) {
      return data.rows
          .where(
            (entry) => entry.isCredit && sources.contains(entry.sourceType),
          )
          .fold<double>(0, (sum, entry) => sum + entry.points);
    }

    final partnerPoints = earnedFor({'PARTNER_PURCHASE', 'PARTNER_PRODUCT_PURCHASE'});
    final storePoints = earnedFor({'STORE_PURCHASE', 'STORE_ORDER'});
    final dailyPoints = earnedFor({'DAILY_LOGIN'});
    final scratchPoints = earnedFor({'DAILY_SCRATCH'});
    final adPoints = earnedFor({'AD_REWARDED'});

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          jovxL10n.pointsSourcesTitle,
          jovxL10n.pointsSourcesHint,
          Icons.donut_small_outlined,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _sourceMetric(
                label: jovxL10n.navPartners,
                points: partnerPoints,
                icon: Icons.handshake_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _sourceMetric(
                label: jovxL10n.navStore,
                points: storePoints,
                icon: Icons.storefront_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _sourceMetric(
                label: jovxL10n.pointsSourceDailyLogin,
                points: dailyPoints,
                icon: Icons.calendar_today_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _sourceMetric(
                label: jovxL10n.pointsSourceScratch,
                points: scratchPoints,
                icon: Icons.auto_awesome,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _sourceMetric(
          label: jovxL10n.pointsSourceWatch,
          points: adPoints,
          icon: Icons.ondemand_video_outlined,
        ),
      ],
    );
  }

  Widget _sourceMetric({
    required String label,
    required num points,
    required IconData icon,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 78),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: JovxColors.mintSoft,
              borderRadius: BorderRadius.circular(JovxRadii.sm),
            ),
            child: Icon(icon, color: JovxColors.emerald, size: 20),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: JovxColors.gray,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  jovxL10n.pointsAmount(_number(points)),
                  textDirection: jovxTextDirection,
                  style: const TextStyle(
                    color: JovxColors.evergreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPointsDetails(PointsSnapshot data) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: JovxColors.softWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .92,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: jovxL10n.commonClose,
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close_rounded),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    jovxL10n.pointsDetails,
                    style: TextStyle(
                      color: JovxColors.evergreen,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _earningRule(data),
            const SizedBox(height: 12),
            _redemptionState(data),
            const SizedBox(height: 18),
            _sourceSummary(data),
            const SizedBox(height: 22),
            Text(
              jovxL10n.pointsCampaignsPaused,
              style: TextStyle(color: JovxColors.gray),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _weeklyHistory(List<PointsEntry> entries) {
    final groups = <DateTime?, List<PointsEntry>>{};
    final sorted = List<PointsEntry>.of(entries)
      ..sort(
        (a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
          a.createdAt?.millisecondsSinceEpoch ?? 0,
        ),
      );
    for (final entry in sorted) {
      DateTime? start;
      if (entry.createdAt != null) {
        start = jovxWeekStart(entry.createdAt!);
      }
      (groups[start] ??= []).add(entry);
    }
    String date(DateTime value) => '${value.day}/${value.month}/${value.year}';
    return groups.entries.map((group) {
      final start = group.key;
      final label = start == null
          ? jovxL10n.pointsUndatedEntries
          : '${date(start)} — ${date(start.add(const Duration(days: 6)))}';
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ExpansionTile(
          key: PageStorageKey('points-week-${start?.toIso8601String()}'),
          initiallyExpanded: start == groups.keys.first,
          leading: const Icon(Icons.date_range_outlined),
          title: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          subtitle: Text(jovxL10n.pointsEntriesShown(group.value.length)),
          childrenPadding: const EdgeInsets.symmetric(horizontal: 8),
          children: group.value.map(_entryCard).toList(),
        ),
      );
    }).toList();
  }

  Future<void> _openFullHistory(PointsSnapshot data) async {
    final accountGeneration = _accountGeneration;
    var rows = List<PointsEntry>.of(data.rows);
    var hasMore = data.hasMore;
    var cursor = data.nextCursor;
    var busy = false;
    var historyError = '';
    var generation = 0;
    final serverPaging = data.hasMore;
    var selected = 'all';

    bool matches(PointsEntry entry) {
      switch (selected) {
        case 'store':
          return entry.sourceType == 'STORE_PURCHASE' ||
              entry.sourceType == 'STORE_ORDER';
        case 'partners':
          return const {'PARTNER_PURCHASE', 'PARTNER_PRODUCT_PURCHASE'}.contains(entry.sourceType);
        case 'rewards':
          return entry.sourceType != 'STORE_PURCHASE' &&
              entry.sourceType != 'STORE_ORDER' &&
              !const {'PARTNER_PURCHASE', 'PARTNER_PRODUCT_PURCHASE'}.contains(entry.sourceType);
        default:
          return true;
      }
    }

    Future<void> fetchPage(
      StateSetter update,
      BuildContext sheet, {
      bool reset = false,
    }) async {
      final request = ++generation;
      update(() {
        busy = true;
        historyError = '';
        if (reset) {
          rows = [];
          cursor = null;
          hasMore = true;
        }
      });
      try {
        final page = await repository.loadHistory(
          filter: selected,
          cursor: cursor,
        );
        if (!sheet.mounted ||
            request != generation ||
            accountGeneration != _accountGeneration)
          return;
        update(() {
          final seen = rows.map((entry) => entry.id).toSet();
          rows = [...rows, ...page.rows.where((entry) => seen.add(entry.id))];
          hasMore = page.hasMore;
          cursor = page.nextCursor;
        });
      } catch (_) {
        if (!sheet.mounted ||
            request != generation ||
            accountGeneration != _accountGeneration)
          return;
        update(() => historyError = jovxL10n.pointsEntriesLoadFailed);
      } finally {
        if (sheet.mounted &&
            request == generation &&
            accountGeneration == _accountGeneration)
          update(() => busy = false);
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: JovxColors.softWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        _historyRoute = ModalRoute.of(sheetContext);
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered = rows.where(matches).toList();
            final weeks = _weeklyHistory(filtered);
            void selectFilter(String value) {
              if (value == selected) return;
              setSheetState(() => selected = value);
              if (serverPaging) fetchPage(setSheetState, context, reset: true);
            }

            return FractionallySizedBox(
              heightFactor: .93,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: jovxL10n.commonClose,
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                jovxL10n.pointsLogTitle,
                                style: TextStyle(
                                  color: JovxColors.evergreen,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                jovxL10n.pointsWeeksNote,
                                style: TextStyle(
                                  color: JovxColors.gray,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 46,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _historyFilterChip(
                          label: jovxL10n.commonAll,
                          value: 'all',
                          selected: selected,
                          onSelected: selectFilter,
                        ),
                        _historyFilterChip(
                          label: jovxL10n.navStore,
                          value: 'store',
                          selected: selected,
                          onSelected: selectFilter,
                        ),
                        _historyFilterChip(
                          label: jovxL10n.navPartners,
                          value: 'partners',
                          selected: selected,
                          onSelected: selectFilter,
                        ),
                        _historyFilterChip(
                          label: jovxL10n.pointsRewards,
                          value: 'rewards',
                          selected: selected,
                          onSelected: selectFilter,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              busy
                                  ? jovxL10n.pointsEntriesLoading
                                  : historyError.isNotEmpty
                                  ? historyError
                                  : jovxL10n.pointsNoEntriesInCategory,
                              style: const TextStyle(color: JovxColors.gray),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: weeks.length,
                            itemBuilder: (_, index) => weeks[index],
                          ),
                  ),
                  if (hasMore || historyError.isNotEmpty)
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => fetchPage(setSheetState, context),
                          child: Text(
                            busy
                                ? jovxL10n.commonLoading
                                : historyError.isNotEmpty
                                ? jovxL10n.commonRetry
                                : jovxL10n.commonLoadMore,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
    _historyRoute = null;
  }

  Widget _historyFilterChip({
    required String label,
    required String value,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    final active = value == selected;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        onSelected: (_) => onSelected(value),
        selectedColor: JovxColors.mintSoft,
        side: BorderSide(
          color: active ? JovxColors.emerald : JovxColors.lightGray,
        ),
        labelStyle: TextStyle(
          color: active ? JovxColors.evergreen : JovxColors.gray,
          fontWeight: active ? FontWeight.w700 : FontWeight.w700,
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: JovxColors.mintSoft,
            borderRadius: BorderRadius.circular(JovxRadii.sm),
          ),
          child: Icon(icon, color: JovxColors.emerald, size: 20),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: JovxColors.evergreen,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: JovxColors.gray, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _entryCard(PointsEntry entry) {
    final credit = entry.isCredit;
    final color = credit ? JovxColors.success : JovxColors.error;
    final sign = credit ? '+' : '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -1),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(JovxRadii.sm),
          ),
          child: Icon(
            credit ? _sourceIcon(entry) : Icons.remove_rounded,
            color: color,
            size: 21,
          ),
        ),
        title: Text(
          _sourceText(entry),
          style: const TextStyle(
            color: JovxColors.evergreen,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (entry.partnerName.isNotEmpty)
              Text(
                entry.partnerName,
                style: const TextStyle(
                  color: JovxColors.evergreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (entry.grossSyp > 0)
              Text(
                jovxL10n.pointsPurchaseValue(_isolate(_money(entry.grossSyp))),
                textDirection: jovxTextDirection,
              ),
            if (entry.createdAt != null)
              Text(
                _dateTime(entry.createdAt!),
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 11, color: JovxColors.gray),
              ),
          ],
        ),
        trailing: Text(
          '$sign${_number(entry.points)}',
          semanticsLabel:
              jovxL10n.pointsEntryAmount(credit ? jovxL10n.pointsEntryAdd : jovxL10n.pointsEntryDeduct, _number(entry.points)),
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // Retained for the explicitly deferred V2 missions migration.
  // ignore: unused_element
  Widget _missionCard(PointsMission mission) {
    final remaining = (mission.targetValue - mission.progressValue).clamp(
      0,
      mission.targetValue,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(JovxSpacing.md),
      decoration: BoxDecoration(
        color: mission.completed ? JovxColors.mintSoft : Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(
          color: mission.completed
              ? JovxColors.emerald.withValues(alpha: .32)
              : JovxColors.evergreen.withValues(alpha: .08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: mission.completed
                      ? JovxColors.emerald
                      : JovxColors.warmSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  mission.completed ? Icons.check_rounded : Icons.flag_outlined,
                  color: mission.completed ? Colors.white : JovxColors.evergreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mission.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: JovxColors.evergreen,
                      ),
                    ),
                    if (mission.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        mission.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: JovxColors.gray,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '+${_number(mission.rewardPoints)}',
                style: const TextStyle(
                  color: JovxColors.emerald,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(JovxRadii.pill),
            child: LinearProgressIndicator(
              value: mission.progress,
              minHeight: 8,
              backgroundColor: JovxColors.mintSoft,
              color: JovxColors.emerald,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  mission.completed
                      ? jovxL10n.pointsMissionCompleted
                      : jovxL10n.pointsMissionProgress(_number(mission.progressValue), _number(mission.targetValue), _number(remaining)),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: mission.completed
                        ? JovxColors.emerald
                        : JovxColors.gray,
                  ),
                ),
              ),
              if (mission.endsAt != null)
                Text(
                  jovxL10n.pointsMissionUntil(mission.endsAt!.day, mission.endsAt!.month),
                  style: const TextStyle(
                    fontSize: 11,
                    color: JovxColors.gray,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _emptyMissions() {
    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(Icons.flag_outlined, color: JovxColors.emerald, size: 30),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jovxL10n.pointsNoMissions,
                    style: TextStyle(
                      color: JovxColors.evergreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    jovxL10n.pointsNoMissionsHint,
                    style: TextStyle(color: JovxColors.gray, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: [
            const Icon(Icons.cloud_off, color: JovxColors.error, size: 34),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: load,
              icon: const Icon(Icons.refresh),
              label: Text(jovxL10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class StoreDeferredBadge extends StatelessWidget {
  const StoreDeferredBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: JovxColors.warmSoft,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Text(
        jovxL10n.commonSoon,
        style: TextStyle(
          color: JovxColors.warning,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _sourceText(PointsEntry entry) {
  switch (entry.sourceType) {
    case 'PARTNER_PRODUCT_PURCHASE':
    case 'PARTNER_PURCHASE':
      return entry.isCredit ? jovxL10n.pointsFromPartnerPurchase : jovxL10n.pointsReversePartnerPurchase;
    case 'STORE_PURCHASE':
    case 'STORE_ORDER':
      return entry.isCredit ? jovxL10n.pointsFromStorePurchase : jovxL10n.pointsReverseStorePurchase;
    case 'DAILY_LOGIN':
      return entry.isCredit ? jovxL10n.pointsFromDailyLogin : jovxL10n.pointsReverseDailyLogin;
    case 'DAILY_SCRATCH':
      return entry.isCredit ? jovxL10n.pointsSourceScratch : jovxL10n.pointsReverseScratch;
    case 'AD_REWARDED':
      return entry.isCredit ? jovxL10n.pointsSourceWatch : jovxL10n.pointsReverseWatch;
    case 'STORE_REDEEM':
    case 'STORE_REWARD_REDEMPTION':
      return jovxL10n.pointsRewardRedeemed;
    case 'STORE_REDEEM_REFUND':
      return jovxL10n.pointsRewardReturned;
    case 'ECONOMY_V2_ROUNDING':
      return jovxL10n.pointsSystemSettlement;
    case 'ADMIN_ADJUSTMENT':
      return jovxL10n.pointsBalanceAdjusted;
    case 'BONUS_CAMPAIGN':
      return jovxL10n.pointsCampaignReward;
    case 'MISSION_REWARD':
      return jovxL10n.pointsMissionReward;
    default:
      return entry.isCredit ? jovxL10n.pointsAdded : jovxL10n.pointsDeducted;
  }
}

IconData _sourceIcon(PointsEntry entry) {
  switch (entry.sourceType) {
    case 'PARTNER_PRODUCT_PURCHASE':
    case 'PARTNER_PURCHASE':
      return Icons.handshake_outlined;
    case 'STORE_PURCHASE':
    case 'STORE_ORDER':
      return Icons.storefront_outlined;
    case 'DAILY_LOGIN':
      return Icons.calendar_today_outlined;
    case 'DAILY_SCRATCH':
      return Icons.auto_awesome;
    case 'AD_REWARDED':
      return Icons.ondemand_video_outlined;
    case 'MISSION_REWARD':
      return Icons.flag_outlined;
    case 'BONUS_CAMPAIGN':
      return Icons.local_offer_outlined;
    case 'STORE_REDEEM_REFUND':
    case 'STORE_REDEEM':
    case 'STORE_REWARD_REDEMPTION':
      return Icons.stars_rounded;
    case 'ECONOMY_V2_ROUNDING':
      return Icons.balance_outlined;
    default:
      return Icons.add_rounded;
  }
}

String _number(num value) {
  final negative = value < 0;
  final absolute = value.abs();
  final fixed = absolute % 1 == 0
      ? absolute.toStringAsFixed(0)
      : absolute.toStringAsFixed(1);
  final parts = fixed.split('.');
  final s = parts.first;
  final out = StringBuffer();

  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) {
      out.write(',');
    }
    out.write(s[i]);
  }

  final fraction = parts.length == 2 ? '.${parts.last}' : '';
  return '${negative ? '-' : ''}$out$fraction';
}

String _money(int value) => JovxCurrency.format(value);

// Isolate numeric runs inside Arabic sentences; dates/signs use separate LTR Text.
String _isolate(String value) => '\u2066$value\u2069';

String _dateTime(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');

  return '$day/$month/${date.year} $hour:$minute';
}
