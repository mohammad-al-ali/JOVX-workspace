import 'package:flutter/foundation.dart';

import '../domain/partner_wallets.dart';

/// The filter of the wallets list. It only chooses which of the loaded rows
/// are shown: the status and the low flag come from the server.
enum WalletListFilter { all, stopped, low }

/// Every partner's wallet, as `GET /admin/wallets` gives it.
class WalletListController extends ChangeNotifier {
  WalletListController(this.repository);

  final PartnerWalletRepository repository;

  List<PartnerWalletSummary> rows = const [];
  WalletListFilter filter = WalletListFilter.all;

  /// Part of a partner's name; every wallet is already loaded.
  String search = '';
  bool loading = false;

  /// A load answered at least once.
  bool loaded = false;

  /// Why the last load failed; null when it did not.
  PartnerWalletFailure? failure;

  bool _disposed = false;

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

  /// Stopped accounts first, then low balances, then the rest.
  List<PartnerWalletSummary> get visible {
    final wanted = search.trim().toLowerCase();
    final kept = [
      for (final row in rowsOf(filter))
        if (row.partnerName.toLowerCase().contains(wanted)) row,
    ];
    return [
      for (final row in kept)
        if (row.stopped) row,
      for (final row in kept)
        if (!row.stopped && row.low) row,
      for (final row in kept)
        if (!row.stopped && !row.low) row,
    ];
  }

  void show(WalletListFilter next) {
    if (filter == next) return;
    filter = next;
    _notify();
  }

  void setSearch(String value) {
    search = value;
    _notify();
  }

  Future<void> load() async {
    if (loading) return;
    loading = true;
    _notify();
    try {
      rows = await repository.summaries();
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

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
