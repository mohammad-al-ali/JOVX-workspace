import 'package:flutter/foundation.dart';

import '../domain/partner_home_repository.dart';
import 'partner_home_failure.dart';
import 'partner_sales_paging.dart';

export 'partner_home_failure.dart';

/// State of the partner's home: the sales list, with the header above it and the
/// wallet balance that drives the low-balance warning. Each part loads and fails on
/// its own, and an earlier answer stays on screen while a reload runs or fails.
class PartnerHomeController extends ChangeNotifier with PartnerSalesPaging {
  PartnerHomeController({required this.repository});

  @override
  final PartnerHomeRepository repository;

  PartnerSection<PartnerHomeHeader> header = const PartnerSection.loading();

  /// `ready(null)` is an account that may not read the wallet.
  PartnerSection<PartnerWalletBalance?> wallet = const PartnerSection.loading();

  /// Reads every part again (first load, pull to refresh).
  Future<void> load() => Future.wait([loadHeader(), loadWallet(), loadSales()]);

  Future<void> loadHeader() async {
    header = PartnerSection.loading(header.value);
    notify();
    try {
      header = PartnerSection.ready(await repository.header());
    } catch (error) {
      header = PartnerSection.failed(partnerHomeFailureOf(error), header.value);
    }
    notify();
  }

  Future<void> loadWallet() async {
    wallet = PartnerSection.loading(wallet.value);
    notify();
    try {
      wallet = PartnerSection.ready(await repository.wallet());
    } catch (error) {
      wallet = PartnerSection.failed(partnerHomeFailureOf(error), wallet.value);
    }
    notify();
  }
}
