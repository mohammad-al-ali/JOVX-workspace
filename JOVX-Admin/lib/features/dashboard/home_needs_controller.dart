import 'package:flutter/foundation.dart';

import '../../core/access/admin_capabilities.dart';
import '../partner_logo_review/domain/partner_logo_review.dart';
import '../partner_wallets/domain/partner_wallets.dart';
import '../product_review/domain/product_review.dart';
import '../renewal_requests/domain/renewal_request.dart';
import '../support/domain/support.dart';

/// Work that waits for a decision of the administration.
enum HomeNeed {
  products(AdminCapability.storeCatalog),
  logos(AdminCapability.partners),
  renewals(AdminCapability.membershipReview),
  walletTopups(AdminCapability.partners),
  walletRefunds(AdminCapability.partners),
  support(AdminCapability.supportOperations);

  const HomeNeed(this.capability);
  final AdminCapability capability;
}

/// How many entries wait; [more] when the server has further pages.
typedef HomeNeedCount = ({int count, bool more});

/// Counts of the waiting work, each read on its own: one that fails leaves the
/// others in place, and its last count stays.
class HomeNeedsController extends ChangeNotifier {
  HomeNeedsController({
    required AdminCapabilities capabilities,
    required this.products,
    required this.logos,
    required this.renewals,
    required this.wallets,
    required this.support,
    DateTime Function()? clock,
  }) : needs = [
         for (final need in HomeNeed.values)
           if (capabilities.allows(need.capability)) need,
       ],
       _clock = clock ?? DateTime.now;

  /// Read lazily, so a repository that cannot be built fails only its count.
  final ProductReviewRepository Function() products;
  final LogoReviewRepository Function() logos;
  final RenewalRequestRepository Function() renewals;
  final PartnerWalletRepository Function() wallets;
  final AdminSupportRepository Function() support;
  final DateTime Function() _clock;

  final List<HomeNeed> needs;
  final counts = <HomeNeed, HomeNeedCount>{};
  final failed = <HomeNeed>{};

  static const _interval = Duration(seconds: 60);
  DateTime? _last;
  Future<void>? _running;
  bool _disposed = false;

  /// [force] false is the quiet refresh of an open page, at most once a minute.
  Future<void> refresh({bool force = true}) {
    final last = _last;
    if (!force && last != null && _clock().difference(last) < _interval) {
      return Future.value();
    }
    return _running ??= _load().whenComplete(() => _running = null);
  }

  Future<void> _load() async {
    _last = _clock();
    await Future.wait(needs.map(_count));
  }

  Future<void> _count(HomeNeed need) async {
    try {
      final count = await _read(need);
      counts[need] = count;
      failed.remove(need);
    } catch (_) {
      failed.add(need);
    }
    if (!_disposed) notifyListeners();
  }

  Future<HomeNeedCount> _read(HomeNeed need) async {
    switch (need) {
      case HomeNeed.products:
        final rows = await products().list(ProductReviewStatus.pending);
        return (count: rows.length, more: false);
      case HomeNeed.logos:
        return (count: (await logos().pending()).length, more: false);
      case HomeNeed.renewals:
        final page = await renewals().list();
        return (count: page.items.length, more: page.hasMore);
      case HomeNeed.walletTopups:
        return _requests(WalletRequestKind.topup);
      case HomeNeed.walletRefunds:
        return _requests(WalletRequestKind.refund);
      case HomeNeed.support:
        const limit = 100;
        final rows = await support().listTickets(
          status: SupportTicketStatus.waitingSupport,
          limit: limit,
        );
        return (count: rows.length, more: rows.length == limit);
    }
  }

  Future<HomeNeedCount> _requests(WalletRequestKind kind) async =>
      (count: (await wallets().pendingRequests(kind)).length, more: false);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
