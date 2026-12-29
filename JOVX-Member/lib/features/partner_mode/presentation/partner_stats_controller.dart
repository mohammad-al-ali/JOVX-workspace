import 'package:flutter/foundation.dart';

import '../domain/partner_home_repository.dart';
import 'partner_home_failure.dart';
import 'partner_sales_paging.dart';

/// State of the dashboard: the figures of the chosen period, and the sales of that
/// period (optionally of one status), read a page at a time. Every figure comes from
/// the server.
class PartnerStatsController extends ChangeNotifier with PartnerSalesPaging {
  PartnerStatsController({required this.repository});

  static const periods = [1, 7, 30];

  @override
  final PartnerHomeRepository repository;

  PartnerSection<PartnerSalesSummary> summary = const PartnerSection.loading();
  int days = 1;

  /// Null lists completed and cancelled sales alike.
  PartnerSaleStatus? status;
  int _summaryEpoch = 0;

  @override
  int? get salesDays => days;

  @override
  PartnerSaleStatus? get salesStatus => status;

  Future<void> load() => Future.wait([loadSummary(), loadSales()]);

  Future<void> loadSummary() async {
    final epoch = ++_summaryEpoch;
    final asked = days;
    // A summary of another period is not shown under this period's chip.
    summary = PartnerSection.loading(summary.value?.days == asked ? summary.value : null);
    notify();
    try {
      final result = await repository.summary(days: asked);
      if (epoch == _summaryEpoch) summary = PartnerSection.ready(result);
    } catch (error) {
      if (epoch == _summaryEpoch) summary = PartnerSection.failed(partnerHomeFailureOf(error), summary.value);
    }
    notify();
  }

  /// Picks the period of the whole page: figures and list.
  Future<void> selectDays(int value) async {
    if (!periods.contains(value) || value == days) return;
    days = value;
    await Future.wait([loadSummary(), reloadSales()]);
  }

  /// Narrows the list only; the figures always count completed sales.
  Future<void> selectStatus(PartnerSaleStatus? value) async {
    if (value == status) return;
    status = value;
    await reloadSales();
  }
}
