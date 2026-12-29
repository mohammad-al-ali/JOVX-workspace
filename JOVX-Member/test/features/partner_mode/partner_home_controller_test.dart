import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_home_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_stats_controller.dart';

import '../../support/fake_partner_home.dart';

PartnerSaleItem _sale(int n) => PartnerSaleItem(
  id: 's$n',
  memberName: 'عضو $n',
  storeName: 'متجر',
  net: 100 * n,
  points: n,
  cancelled: false,
  createdAt: null,
);

List<PartnerSaleItem> _sales(int count) => [for (var i = 1; i <= count; i++) _sale(i)];

/// Holds a chosen page back, or refuses it.
class _SlowPages extends FakePartnerHome {
  _SlowPages(int count) : super(recent: _sales(count));

  Completer<void>? hold;
  Object? fail;

  @override
  Future<List<PartnerSaleItem>> sales({
    required int offset,
    required int limit,
    int? days,
    PartnerSaleStatus? status,
  }) async {
    final wait = offset > 0 ? hold : null;
    if (wait != null) await wait.future;
    final f = fail;
    if (f != null) throw f;
    return super.sales(offset: offset, limit: limit, days: days, status: status);
  }
}

void main() {
  group('PartnerHomeController', () {
    test('reads the header, the wallet and the first page of sales', () async {
      final repo = FakePartnerHome(balance: 100, lowThreshold: 200, recent: _sales(25));
      final c = PartnerHomeController(repository: repo);
      await c.load();
      expect(c.header.value!.partnerName, 'شريك التجربة');
      expect(c.wallet.value!.low, isTrue, reason: 'the server\'s threshold decides, not the phone');
      expect(c.sales.value, hasLength(20));
      expect(c.hasMore, isTrue);
      expect(repo.summaryCalls, isEmpty, reason: 'the home shows sales only');
      c.dispose();
    });

    test('a failing wallet leaves the sales on screen', () async {
      final repo = FakePartnerHome(recent: _sales(1), failWallet: JovxApiException('NETWORK_ERROR'));
      final c = PartnerHomeController(repository: repo);
      await c.load();
      expect(c.wallet.failure, PartnerHomeFailure.network);
      expect(c.sales.value, hasLength(1));
      c.dispose();
    });

    test('a page asked for twice is read once', () async {
      final repo = _SlowPages(45)..hold = Completer<void>();
      final c = PartnerHomeController(repository: repo);
      await c.load();
      final first = c.loadMore();
      final second = c.loadMore();
      repo.hold!.complete();
      await Future.wait([first, second]);
      expect(c.sales.value, hasLength(40));
      expect(repo.salesPageCalls, 2);
      c.dispose();
    });

    test('a page that arrives after a reload is dropped', () async {
      final repo = _SlowPages(45)..hold = Completer<void>();
      final c = PartnerHomeController(repository: repo);
      await c.load();
      final late = c.loadMore();
      await c.loadSales();
      repo.hold!.complete();
      await late;
      expect(c.sales.value, hasLength(20));
      expect(c.loadingMore, isFalse);
      c.dispose();
    });

    test('a failed page is asked again only on retry', () async {
      final repo = _SlowPages(25);
      final c = PartnerHomeController(repository: repo);
      await c.load();
      repo.fail = JovxApiException('NETWORK_ERROR');
      await c.loadMore();
      expect(c.moreFailure, PartnerHomeFailure.network);
      expect(c.sales.value, hasLength(20));
      repo.fail = null;
      await c.loadMore();
      expect(c.sales.value, hasLength(20), reason: 'scrolling does not hammer a failing server');
      await c.retryMore();
      expect(c.sales.value, hasLength(25));
      expect(c.hasMore, isFalse);
      c.dispose();
    });

    test('a signed-out answer is told apart from a network failure', () {
      expect(partnerHomeFailureOf(JovxApiException('AUTH_REQUIRED')), PartnerHomeFailure.signedOut);
      expect(partnerHomeFailureOf(JovxApiException('X', status: 401)), PartnerHomeFailure.signedOut);
      expect(partnerHomeFailureOf(JovxApiException('X', status: 403)), PartnerHomeFailure.forbidden);
      expect(partnerHomeFailureOf(JovxApiException('NETWORK_ERROR')), PartnerHomeFailure.network);
      expect(partnerHomeFailureOf(StateError('x')), PartnerHomeFailure.other);
    });
  });

  group('PartnerStatsController', () {
    test('choosing a period reads that period from the server only', () async {
      final repo = FakePartnerHome();
      final c = PartnerStatsController(repository: repo);
      await c.load();
      await c.selectDays(7);
      await c.selectDays(7);
      await c.selectDays(99);
      expect(repo.summaryCalls, [1, 7]);
      expect(c.summary.value!.sales, 21);
      c.dispose();
    });

    test('reads the sales list a page at a time', () async {
      final c = PartnerStatsController(repository: FakePartnerHome(recent: _sales(25)));
      await c.load();
      expect(c.sales.value, hasLength(20));
      await c.loadMore();
      expect(c.sales.value, hasLength(25));
      expect(c.hasMore, isFalse);
      c.dispose();
    });
  });
}
