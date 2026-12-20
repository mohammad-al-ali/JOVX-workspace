import 'package:flutter/foundation.dart';

import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_home_repository.dart';

/// Why one part of the home could not be read.
enum PartnerHomeFailure { signedOut, forbidden, network, other }

PartnerHomeFailure partnerHomeFailureOf(Object error) {
  if (error is! JovxApiException) return PartnerHomeFailure.other;
  if (error.code == 'AUTH_REQUIRED' || error.status == 401) return PartnerHomeFailure.signedOut;
  if (error.status == 403) return PartnerHomeFailure.forbidden;
  if (error.code == 'NETWORK_ERROR') return PartnerHomeFailure.network;
  return PartnerHomeFailure.other;
}

/// One independently loaded part of the home.
@immutable
final class PartnerSection<T> {
  const PartnerSection.loading([this.value]) : failure = null, loading = true;
  const PartnerSection.ready(this.value) : failure = null, loading = false;
  const PartnerSection.failed(this.failure, [this.value]) : loading = false;

  final bool loading;
  final T? value;
  final PartnerHomeFailure? failure;

  bool get hasValue => value != null;
  bool get failed => failure != null;
}

/// State of the partner's home: the header, the wallet balance, the sales summary for
/// the chosen period and the latest sales. Each part loads and fails on its own, and
/// an earlier answer stays on screen while a reload runs or fails.
class PartnerHomeController extends ChangeNotifier {
  PartnerHomeController({required this.repository});

  static const periods = [1, 7, 30];

  final PartnerHomeRepository repository;

  PartnerSection<PartnerHomeHeader> header = const PartnerSection.loading();

  /// `ready(null)` is an account that may not read the wallet.
  PartnerSection<PartnerWalletBalance?> wallet = const PartnerSection.loading();
  PartnerSection<PartnerSalesSummary> summary = const PartnerSection.loading();
  PartnerSection<List<PartnerSaleItem>> recent = const PartnerSection.loading();

  int days = 1;
  bool _disposed = false;
  int _summaryEpoch = 0;

  /// Reads every part again (first load, pull to refresh).
  Future<void> load() => Future.wait([loadHeader(), loadWallet(), loadSummary(), loadRecent()]);

  Future<void> loadHeader() async {
    header = PartnerSection.loading(header.value);
    _notify();
    try {
      header = PartnerSection.ready(await repository.header());
    } catch (error) {
      header = PartnerSection.failed(partnerHomeFailureOf(error), header.value);
    }
    _notify();
  }

  Future<void> loadWallet() async {
    wallet = PartnerSection.loading(wallet.value);
    _notify();
    try {
      wallet = PartnerSection.ready(await repository.wallet());
    } catch (error) {
      wallet = PartnerSection.failed(partnerHomeFailureOf(error), wallet.value);
    }
    _notify();
  }

  Future<void> loadSummary() async {
    final epoch = ++_summaryEpoch;
    final asked = days;
    // A summary of another period is not shown under this period's chip.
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

  Future<void> loadRecent() async {
    recent = PartnerSection.loading(recent.value);
    _notify();
    try {
      recent = PartnerSection.ready(await repository.recentSales());
    } catch (error) {
      recent = PartnerSection.failed(partnerHomeFailureOf(error), recent.value);
    }
    _notify();
  }

  /// Picks the period of the summary and reads it.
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
