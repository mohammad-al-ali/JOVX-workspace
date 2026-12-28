import 'package:flutter/foundation.dart';

import '../domain/partner_wallets.dart';

/// The chips above the wallets list. They only choose which of the loaded
/// rows are shown: the status and the low flag come from the server.
enum WalletListFilter { stopped, low, all }

/// Every partner's wallet, as `GET /admin/wallets` gives it.
class WalletListController extends ChangeNotifier {
  WalletListController(this.repository);

  final PartnerWalletRepository repository;

  List<PartnerWalletSummary> rows = const [];
  WalletListFilter filter = WalletListFilter.stopped;
  bool loading = false;

  /// A load answered at least once.
  bool loaded = false;

  /// Why the last load failed; null when it did not.
  PartnerWalletFailure? failure;

  bool _disposed = false;

  /// The reader chose a filter; until then the first load picks one.
  bool _chosen = false;

  /// The loaded rows [filter] keeps.
  List<PartnerWalletSummary> rowsOf(WalletListFilter filter) =>
      switch (filter) {
        WalletListFilter.all => rows,
        WalletListFilter.stopped => [
          for (final row in rows)
            if (row.stopped) row,
        ],
        WalletListFilter.low => [
          for (final row in rows)
            if (row.low) row,
        ],
      };

  List<PartnerWalletSummary> get visible => rowsOf(filter);

  void show(WalletListFilter next) {
    _chosen = true;
    if (filter == next) return;
    filter = next;
    _notify();
  }

  Future<void> load() async {
    if (loading) return;
    loading = true;
    _notify();
    try {
      rows = await repository.summaries();
      if (!_chosen) filter = _firstWorthReading();
      failure = null;
      loaded = true;
    } on PartnerWalletException catch (error) {
      failure = error.reason;
    } catch (_) {
      failure = PartnerWalletFailure.unknown;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Stopped accounts first, then low balances; never an empty list while there
  /// are wallets to show.
  WalletListFilter _firstWorthReading() => WalletListFilter.values.firstWhere(
    (candidate) => rowsOf(candidate).isNotEmpty,
    orElse: () => WalletListFilter.all,
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
