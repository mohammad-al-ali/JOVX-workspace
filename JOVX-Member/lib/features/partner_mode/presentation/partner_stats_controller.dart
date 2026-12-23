import 'package:flutter/foundation.dart';

import '../domain/partner_home_repository.dart';
import 'partner_home_controller.dart';

/// State of the statistics page: the summary of the chosen period and the sales
/// list, read a page at a time. Every figure comes from the server.
class PartnerStatsController extends ChangeNotifier {
  PartnerStatsController({required this.repository});

  static const pageSize = 20;
  static const periods = PartnerHomeController.periods;

  final PartnerHomeRepository repository;

  PartnerSection<PartnerSalesSummary> summary = const PartnerSection.loading();
  PartnerSection<List<PartnerSaleItem>> sales = const PartnerSection.loading();
  int days = 1;
  bool hasMore = false;
  bool loadingMore = false;
  bool _disposed = false;
  int _summaryEpoch = 0;

  Future<void> load() => Future.wait([loadSummary(), loadSales()]);

  Future<void> loadSummary() async {
    final epoch = ++_summaryEpoch;
    final asked = days;
    summary = PartnerSection.loading(summary.value?.days == asked ? summary.value : null);
    _notify();
    try {
      final result = await repository.summary(days: asked);
      if (epoch == _summaryEpoch) summary = PartnerSection.ready(result);
    } catch (error) {
      if (epoch == _summaryEpoch) summary = PartnerSection.failed(partnerHomeFailureOf(error), summary.value);
    }
    _notify();
  }

  Future<void> loadSales() async {
    sales = PartnerSection.loading(sales.value);
    _notify();
    try {
      final page = await repository.sales(offset: 0, limit: pageSize);
      sales = PartnerSection.ready(page);
      hasMore = page.length == pageSize;
    } catch (error) {
      sales = PartnerSection.failed(partnerHomeFailureOf(error), sales.value);
    }
    _notify();
  }

  Future<void> loadMore() async {
    final current = sales.value;
    if (current == null || loadingMore || !hasMore) return;
    loadingMore = true;
    _notify();
    try {
      final page = await repository.sales(offset: current.length, limit: pageSize);
      sales = PartnerSection.ready([...current, ...page]);
      hasMore = page.length == pageSize;
    } catch (error) {
      sales = PartnerSection.failed(partnerHomeFailureOf(error), current);
    }
    loadingMore = false;
    _notify();
  }

  Future<void> selectDays(int value) {
    if (!periods.contains(value) || value == days) return Future.value();
    days = value;
    return loadSummary();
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
