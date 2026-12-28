import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../../partner_wallets/presentation/partner_wallet_screen.dart';
import '../domain/points_report.dart';
import '../points_report_providers.dart';
import 'points_now_tab.dart';
import 'points_period_tab.dart';
import 'points_report_strings.dart';

/// The points report: where every point is now, and the partners' movements
/// in a period. Each tab loads and fails on its own.
class PointsReportScreen extends ConsumerStatefulWidget {
  const PointsReportScreen({super.key});

  @override
  ConsumerState<PointsReportScreen> createState() => _PointsReportScreenState();
}

class _PointsReportScreenState extends ConsumerState<PointsReportScreen> {
  PointsOverview? overview;
  PointsPeriod? period;
  PointsReportFailure? overviewFailure;
  PointsReportFailure? periodFailure;
  DateTimeRange? chosen;

  PointsReportRepository get _repository => ref.read(pointsReportRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _loadOverview();
    _loadPeriod();
  }

  /// A first load shows the spinner; [keep] (pull to refresh) leaves what is
  /// shown in place and only says when reading again failed.
  Future<void> _loadOverview({bool keep = false}) async {
    if (!keep) {
      setState(() {
        overview = null;
        overviewFailure = null;
      });
    }
    try {
      final loaded = await _repository.overview();
      if (mounted) setState(() => overview = loaded);
    } on PointsReportException catch (error) {
      if (!mounted) return;
      if (keep) {
        showAdminSnack(
          context,
          PointsReportStrings.failure(error.reason),
          error: true,
        );
      } else {
        setState(() => overviewFailure = error.reason);
      }
    }
  }

  Future<void> _loadPeriod({bool keep = false}) async {
    if (!keep) {
      setState(() {
        period = null;
        periodFailure = null;
      });
    }
    try {
      final loaded = await _repository.period(
        from: chosen?.start,
        to: chosen?.end,
      );
      if (mounted) setState(() => period = loaded);
    } on PointsReportException catch (error) {
      if (!mounted) return;
      if (keep) {
        showAdminSnack(
          context,
          PointsReportStrings.failure(error.reason),
          error: true,
        );
      } else {
        setState(() => periodFailure = error.reason);
      }
    }
  }

  Future<void> _changePeriod() async {
    final current = period;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: current == null ? chosen : DateTimeRange(start: current.from, end: current.to),
    );
    if (picked == null) return;
    chosen = picked;
    await _loadPeriod();
  }

  Future<void> _openPartner(PointsHolder partner) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PartnerWalletScreen(partnerId: partner.id, partnerName: partner.name),
      ),
    );
    if (mounted) await _loadOverview();
  }

  Widget _state(PointsReportFailure? failure, VoidCallback retry) => failure == null
      ? const Center(child: CircularProgressIndicator())
      : AdminLoadProblem(message: PointsReportStrings.failure(failure), onRetry: retry);

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text(PointsReportStrings.title),
        bottom: const TabBar(
          tabs: [
            Tab(text: PointsReportStrings.tabNow),
            Tab(text: PointsReportStrings.tabPeriod),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          switch (overview) {
            final loaded? => RefreshIndicator(
              onRefresh: () => _loadOverview(keep: true),
              child: PointsNowTab(
                overview: loaded,
                onOpenPartner: _openPartner,
              ),
            ),
            null => _state(overviewFailure, _loadOverview),
          },
          switch (period) {
            final loaded? => RefreshIndicator(
              onRefresh: () => _loadPeriod(keep: true),
              child: PointsPeriodTab(
                period: loaded,
                onChangePeriod: _changePeriod,
              ),
            ),
            null => _state(periodFailure, _loadPeriod),
          },
        ],
      ),
    ),
  );
}
