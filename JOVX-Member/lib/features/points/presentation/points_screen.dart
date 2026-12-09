import '../../../core/utils/jovx_week.dart';
import '../../../core/widgets/catalog_product_image.dart';
import '../../../core/storage/session_store.dart';
import 'package:flutter/material.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../ads/presentation/rewarded_ads_screen.dart';
import '../../daily_rewards/presentation/daily_prizes_screen.dart';
import '../data/points_repository.dart';
import '../domain/points_models.dart';
import 'points_view_state.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class PointsScreen extends StatefulWidget {
  final JovxController? controller;
  final PointsRepository? repository;
  final bool historyOnly;

  const PointsScreen({
    super.key,
    this.controller,
    this.repository,
    this.historyOnly = false,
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
    redeemingProduct = '';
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
  String redeemingProduct = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    snapshot = repository.cachedSnapshot;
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

  PointsViewState _view(PointsSnapshot data) =>
      PointsViewState(data, fresh: !refreshing && error.isEmpty);

  Future<void> load({bool refresh = false}) async {
    if (_requestRunning) return;
    _requestRunning = true;
    final generation = ++_loadGeneration;
    loading = snapshot == null;
    refreshing = true;

    error = '';
    if (mounted) setState(() {});

    try {
      final result = await repository.load();
      if (!mounted || generation != _loadGeneration) return;
      snapshot = result;
      final balance = snapshot?.balance;
      if (balance != null)
        widget.controller?.acceptAuthoritativePointsBalance(balance);
      missions = const [];
    } on JovxApiException catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      error = pointsErrorText(e);
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      error = 'تعذر تحميل النقاط والمكافآت.';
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
    if (widget.historyOnly) {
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
        appBar: AppBar(title: const Text('سجل النقاط والمكافآت')),
        body: Center(
          child: error.isNotEmpty
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error),
                    TextButton(
                      onPressed: () => load(refresh: true),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                )
              : _historyOpened
              ? const SizedBox.shrink()
              : const CircularProgressIndicator(),
        ),
      );
    }
    final rewards =
        data?.rewards.where((reward) => reward.pointsPrice > 0).toList() ??
        const <PointsReward>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('متجر النقاط'),
        actions: [
          IconButton(
            key: const Key('points-history-action'),
            tooltip: 'سجل حركات النقاط الأسبوعي',
            onPressed: data == null ? null : () => _openFullHistory(data),
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            tooltip: 'تفاصيل النقاط',
            onPressed: data == null ? null : () => _openPointsDetails(data),
            icon: const Icon(Icons.info_outline_rounded),
          ),
          IconButton(
            tooltip: 'تحديث',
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
                    const SizedBox(height: 22),
                    _sectionHeader(
                      'منتجات ومكافآت بالنقاط',
                      _view(data).redemptionLabel,
                      Icons.stars_rounded,
                    ),
                    const SizedBox(height: 10),
                    if (rewards.isEmpty)
                      _emptyRewards()
                    else
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final scale =
                              MediaQuery.textScalerOf(context).scale(14) / 14;
                          final columns =
                              constraints.maxWidth < 300 || scale > 1.3 ? 1 : 2;
                          return Column(
                            children: [
                              for (var start = 0; start < rewards.length; start += columns) ...[
                                if (start > 0) const SizedBox(height: 12),
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      for (var offset = 0; offset < columns; offset++) ...[
                                        if (offset > 0) const SizedBox(width: 12),
                                        Expanded(
                                          child: start + offset < rewards.length
                                              ? _rewardCard(rewards[start + offset], data)
                                              : const SizedBox.shrink(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _pointsHero(PointsSnapshot data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final height =
            (constraints.maxWidth / 2).clamp(210.0, 300.0) *
            (scale > 1 ? scale : 1);
        return Container(
          key: const Key('points-balance'),
          constraints: BoxConstraints(minHeight: height),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: JovxColors.evergreen,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/visual_identity/points_store_banner.webp',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                heightFactor: 1,
                child: FractionallySizedBox(
                  widthFactor: .60,
                  child: Padding(
                    padding: const EdgeInsets.all(JovxSpacing.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'متجر النقاط',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'حوّل نقاطك إلى مكافآت',
                          style: TextStyle(
                            color: JovxColors.mint,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          data.isFamilyWallet
                              ? 'رصيد نقاط العائلة'
                              : 'رصيد نقاطي',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.stars_rounded,
                                color: Color(0xFFFFE8B9),
                                size: 25,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                _number(data.balance),
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (data.balanceValueSyp > 0) ...[
                          const SizedBox(height: 5),
                          Text(
                            'قيمتها ${_isolate(_money(data.balanceValueSyp))} ل.س',
                            key: const Key('points-value'),
                            style: const TextStyle(
                              color: JovxColors.mint,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
        const SizedBox(height: 6),
        _statusLine(
          view.redemptionLabel,
          view.redemptionBlock == null,
          key: const Key('points-redemption-state'),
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

  // Retained for the controlled Watch & Earn relaunch.
  // ignore: unused_element
  Widget _watchAndEarnCard() {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(JovxRadii.md),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RewardedAdsScreen(controller: widget.controller),
            ),
          );
          if (mounted) await load(refresh: true);
        },
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: JovxColors.mintSoft,
                  borderRadius: BorderRadius.circular(JovxRadii.md),
                ),
                child: const Icon(
                  Icons.play_circle_fill_rounded,
                  color: JovxColors.emerald,
                  size: 30,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'شاهد واربح',
                      style: TextStyle(
                        color: JovxColors.evergreen,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'شاهد فيديوهات قصيرة للنهاية وخذ نقاط إضافية.',
                      style: TextStyle(color: JovxColors.gray, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left_rounded, color: JovxColors.gray),
            ],
          ),
        ),
      ),
    );
  }

  Widget _redemptionState(PointsSnapshot data) {
    return const Text(
      'النقاط على قيمة البضاعة بعد الخصم. التوصيل والدفع بالنقاط لا يكسبان نقاطًا. '
      'كسور المشتريات تتراكم ولا تضيع. رصيدك الحالي محفوظ.',
      style: TextStyle(color: JovxColors.gray, height: 1.5),
    );
  }

  Widget _familyWalletNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: JovxColors.evergreen),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'الحركات المعروضة هنا هي مساهمتك أنت. الرقم الكبير بالأعلى هو رصيد العائلة كله.',
              style: TextStyle(
                color: JovxColors.evergreen,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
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
          'مصادر نقاطك',
          'اعرف من وين جمعت رصيدك',
          Icons.donut_small_outlined,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _sourceMetric(
                label: 'الشركاء',
                points: partnerPoints,
                icon: Icons.handshake_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _sourceMetric(
                label: 'المتجر',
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
                label: 'الدخول اليومي',
                points: dailyPoints,
                icon: Icons.calendar_today_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _sourceMetric(
                label: 'امسح واربح',
                points: scratchPoints,
                icon: Icons.auto_awesome,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _sourceMetric(
          label: 'شاهد واربح',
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
                  '${_number(points)} نقطة',
                  textDirection: TextDirection.rtl,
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
                  tooltip: 'إغلاق',
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close_rounded),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'تفاصيل النقاط',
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
            if (data.membershipKind == 'family') ...[
              _familyWalletNotice(),
              const SizedBox(height: 12),
            ],
            _earningRule(data),
            const SizedBox(height: 12),
            _redemptionState(data),
            const SizedBox(height: 18),
            _sourceSummary(data),
            const SizedBox(height: 22),
            const Text(
              'الحملات والمهام الترويجية متوقفة حاليًا.',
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
          ? 'حركات بدون تاريخ'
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
          subtitle: Text('${group.value.length} حركة معروضة'),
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
        update(() => historyError = 'تعذر تحميل الحركات. حاول مجددًا.');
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
                          tooltip: 'إغلاق',
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                        const SizedBox(width: 4),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'سجل النقاط',
                                style: TextStyle(
                                  color: JovxColors.evergreen,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'أسابيع من السبت إلى الجمعة · توقيت سوريا',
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
                  if (widget.historyOnly)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Card(
                        child: ListTile(
                          key: const Key('points-daily-prizes'),
                          leading: const Icon(Icons.redeem),
                          title: const Text('جوائزي اليومية'),
                          subtitle: const Text('تفاصيل الجوائز ورموز الاستلام'),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => Navigator.push(
                            sheetContext,
                            MaterialPageRoute(
                              builder: (_) => const DailyPrizesScreen(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  SizedBox(
                    height: 46,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _historyFilterChip(
                          label: 'الكل',
                          value: 'all',
                          selected: selected,
                          onSelected: selectFilter,
                        ),
                        _historyFilterChip(
                          label: 'المتجر',
                          value: 'store',
                          selected: selected,
                          onSelected: selectFilter,
                        ),
                        _historyFilterChip(
                          label: 'الشركاء',
                          value: 'partners',
                          selected: selected,
                          onSelected: selectFilter,
                        ),
                        _historyFilterChip(
                          label: 'المكافآت',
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
                                  ? 'جارٍ تحميل الحركات…'
                                  : historyError.isNotEmpty
                                  ? historyError
                                  : 'لا توجد حركات ضمن هذا التصنيف.',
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
                                ? 'جارٍ التحميل…'
                                : historyError.isNotEmpty
                                ? 'إعادة المحاولة'
                                : 'تحميل المزيد',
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
                'قيمة الشراء: ${_isolate(_money(entry.grossSyp))} ل.س',
                textDirection: TextDirection.rtl,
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
              '${credit ? 'إضافة' : 'خصم'} ${_number(entry.points)} نقطة',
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

  Widget _rewardCard(PointsReward reward, PointsSnapshot data) {
    final price = reward.pointsPrice;
    final collected = data.balance.clamp(0, price > 0 ? price : 0).toInt();
    final missing = (price - collected).clamp(0, price > 0 ? price : 0).toInt();
    final progress = price > 0
        ? (collected / price).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final reason = _view(
      data,
    ).rewardBlock(reward, busy: redeemingProduct.isNotEmpty);
    return Container(
      key: Key('reward-${reward.productCode}'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE4E9E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ColoredBox(
              color: const Color(0xFFF3F2EB),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CatalogProductImage(
                    productCode: reward.productCode,
                    imageUrl: reward.imageUrl,
                    fit: BoxFit.contain,
                    fallbackBuilder: _rewardFallback,
                  ),
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: JovxColors.evergreen,
                        borderRadius: BorderRadius.circular(JovxRadii.lg),
                      ),
                      child: const Text(
                        'بالنقاط',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: Padding(
            padding: const EdgeInsets.all(JovxSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(14) * 2.8,
                  child: Text(
                    reward.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: JovxColors.evergreen,
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reward.sellerName.isEmpty
                      ? 'مكافأة من متجر النقاط'
                      : reward.sellerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: JovxColors.gray,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_number(price)} نقطة',
                  style: const TextStyle(
                    color: JovxColors.evergreen,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'جمعت ${_number(collected)} من ${_number(price)}',
                  style: const TextStyle(
                    color: JovxColors.gray,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(JovxRadii.pill),
                  child: LinearProgressIndicator(
                    key: Key('reward-progress-${reward.productCode}'),
                    value: progress,
                    minHeight: 6,
                    color: JovxColors.emerald,
                    backgroundColor: JovxColors.mintSoft,
                    semanticsLabel:
                        'تقدم جمع نقاط المكافأة: ${_number(collected)} من ${_number(price)} نقطة',
                    semanticsValue: (progress * 100).round().toString(),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  missing > 0
                      ? 'تحتاج ${_number(missing)} نقطة'
                      : 'اكتملت نقاط المكافأة',
                  style: const TextStyle(
                    color: JovxColors.evergreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (reason != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    reason,
                    key: Key('reward-reason-${reward.productCode}'),
                    style: const TextStyle(
                      color: JovxColors.gray,
                      fontSize: 11,
                    ),
                  ),
                ],
                const Spacer(),
                const SizedBox(height: 10),
                FilledButton(
                  key: Key('redeem-${reward.productCode}'),
                  onPressed: reason == null ? () => _redeem(reward) : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: JovxColors.evergreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: redeemingProduct == reward.productCode
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'استبدال',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Future<void> _redeem(PointsReward reward) async {
    final account = _accountGeneration;
    bool currentAccount() => mounted && account == _accountGeneration;
    final data = snapshot;
    if (data == null ||
        _view(data).rewardBlock(reward, busy: redeemingProduct.isNotEmpty) !=
            null)
      return;
    final approved = await showJovxConfirm(context, title: 'تأكيد الاستبدال', body: 'سيتم خصم ${_number(reward.pointsPrice)} نقطة مقابل ${reward.name}. العملية تسجل فوراً في محفظتك.', confirmText: 'تأكيد', cancelText: 'إلغاء');
    if (approved != true || !currentAccount()) return;
    final current = snapshot;
    if (current == null ||
        _view(current).rewardBlock(reward, busy: redeemingProduct.isNotEmpty) !=
            null)
      return;

    setState(() => redeemingProduct = reward.productCode);
    try {
      final result = await repository.redeemStoreProduct(
        productCode: reward.productCode,
      );
      if (!currentAccount()) return;
      final orderNumber = (result['order_number'] ?? '').toString();
      showJovxSnack(context, orderNumber.isEmpty
                ? 'تم استبدال النقاط بنجاح.'
                : 'تم الاستبدال بنجاح · الطلب $orderNumber');
      await load(refresh: true);
    } on JovxApiException catch (e) {
      if (!currentAccount()) return;
      showJovxSnack(context, pointsErrorText(e));
    } catch (_) {
      if (!currentAccount()) return;
      showJovxSnack(context, 'تعذر تأكيد الاستبدال. حدّث الرصيد والسجل قبل المحاولة مجددًا.');
    } finally {
      if (currentAccount()) setState(() => redeemingProduct = '');
    }
  }

  Widget _rewardFallback() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [JovxColors.mintSoft, Colors.white],
        ),
      ),
      child: Center(
        child: Icon(Icons.stars_rounded, color: JovxColors.emerald),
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
                      ? 'اكتملت المهمة وتمت إضافة المكافأة'
                      : '${_number(mission.progressValue)} / ${_number(mission.targetValue)} · باقي ${_number(remaining)}',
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
                  'حتى ${mission.endsAt!.day}/${mission.endsAt!.month}',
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
    return const Card(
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
                    'لا توجد مهمات فعّالة الآن',
                    style: TextStyle(
                      color: JovxColors.evergreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'ستظهر المهمة الجديدة هنا تلقائياً عند إطلاقها.',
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

  Widget _emptyRewards() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(Icons.stars_rounded, color: JovxColors.emerald, size: 42),
            SizedBox(height: 8),
            Text(
              'لا توجد منتجات أو مكافآت بالنقاط حالياً',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: JovxColors.evergreen,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'عند إضافة مكافآت JOVX ستظهر هون تلقائياً.',
              textAlign: TextAlign.center,
              style: TextStyle(color: JovxColors.gray),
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
              label: const Text('إعادة المحاولة'),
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
      child: const Text(
        'قريباً',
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
      return entry.isCredit ? 'شراء لدى شريك' : 'عكس نقاط شراء لدى شريك';
    case 'STORE_PURCHASE':
    case 'STORE_ORDER':
      return entry.isCredit ? 'شراء من المتجر' : 'عكس نقاط شراء من المتجر';
    case 'DAILY_LOGIN':
      return entry.isCredit ? 'مكافأة دخول يومي' : 'عكس مكافأة دخول يومي';
    case 'DAILY_SCRATCH':
      return entry.isCredit ? 'امسح واربح' : 'عكس مكافأة امسح واربح';
    case 'AD_REWARDED':
      return entry.isCredit ? 'شاهد واربح' : 'عكس نقاط إعلان';
    case 'STORE_REDEEM':
    case 'STORE_REWARD_REDEMPTION':
      return 'استبدال مكافأة';
    case 'STORE_REDEEM_REFUND':
      return 'إعادة نقاط مكافأة ملغاة';
    case 'ECONOMY_V2_ROUNDING':
      return 'تسوية اعتماد نظام النقاط';
    case 'ADMIN_ADJUSTMENT':
      return 'تعديل رصيد النقاط';
    case 'BONUS_CAMPAIGN':
      return 'مكافأة حملة';
    case 'MISSION_REWARD':
      return 'مكافأة مهمة';
    default:
      return entry.isCredit ? 'إضافة نقاط' : 'خصم نقاط';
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
