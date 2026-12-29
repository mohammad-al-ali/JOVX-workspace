import 'package:flutter/foundation.dart';

import '../domain/partner_home_repository.dart';
import 'partner_home_failure.dart';

/// The partner's sales, newest first, read from the server a page at a time.
mixin PartnerSalesPaging on ChangeNotifier {
  static const pageSize = 20;

  PartnerHomeRepository get repository;

  /// What narrows the list; null lists everything.
  @protected
  int? get salesDays => null;
  @protected
  PartnerSaleStatus? get salesStatus => null;

  /// The list as far as it has been read; its failure is the first page's.
  PartnerSection<List<PartnerSaleItem>> sales = const PartnerSection.loading();

  /// Why the next page could not be read. Scrolling does not ask again until a retry.
  PartnerHomeFailure? moreFailure;
  bool hasMore = false;
  bool loadingMore = false;
  int _salesEpoch = 0;
  bool _disposed = false;

  /// Reads the first page again (first load, pull to refresh, after a sale).
  Future<void> loadSales() async {
    final epoch = ++_salesEpoch;
    sales = PartnerSection.loading(sales.value);
    moreFailure = null;
    loadingMore = false;
    notify();
    try {
      final page = await repository.sales(offset: 0, limit: pageSize, days: salesDays, status: salesStatus);
      if (epoch != _salesEpoch) return;
      sales = PartnerSection.ready(page);
      hasMore = page.length == pageSize;
    } catch (error) {
      if (epoch != _salesEpoch) return;
      sales = PartnerSection.failed(partnerHomeFailureOf(error), sales.value);
    }
    notify();
  }

  /// Reads the list under new filters: rows of the old ones are not shown meanwhile.
  @protected
  Future<void> reloadSales() {
    sales = const PartnerSection.loading();
    hasMore = false;
    return loadSales();
  }

  /// Appends the next page. Safe to call on every scroll: it does nothing while a
  /// page is on its way, after the last page, or after a page failed.
  Future<void> loadMore() async {
    final current = sales.value;
    if (current == null || sales.loading || loadingMore || !hasMore || moreFailure != null) return;
    final epoch = _salesEpoch;
    loadingMore = true;
    notify();
    try {
      final page = await repository.sales(offset: current.length, limit: pageSize, days: salesDays, status: salesStatus);
      // A reload started meanwhile: this page belongs to the old list.
      if (epoch != _salesEpoch) return;
      sales = PartnerSection.ready([...current, ...page]);
      hasMore = page.length == pageSize;
    } catch (error) {
      if (epoch != _salesEpoch) return;
      moreFailure = partnerHomeFailureOf(error);
    }
    loadingMore = false;
    notify();
  }

  /// Asks again for the page that failed.
  Future<void> retryMore() {
    moreFailure = null;
    return loadMore();
  }

  /// [notifyListeners], ignored once the controller is disposed.
  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
