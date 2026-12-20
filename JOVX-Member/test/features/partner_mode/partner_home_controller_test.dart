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

void main() {
  group('PartnerHomeController', () {
    test('loads every part and keeps them independent', () async {
      final repo = FakePartnerHome(balance: 100, lowThreshold: 200, recent: [_sale(1)]);
      final c = PartnerHomeController(repository: repo);
      await c.load();
      expect(c.header.value!.partnerName, 'شريك التجربة');
      expect(c.wallet.value!.balance, 100);
      expect(c.wallet.value!.low, isTrue, reason: 'the server\'s threshold decides, not the phone');
      expect(c.summary.value!.days, 1);
      expect(c.recent.value, hasLength(1));
      c.dispose();
    });

    test('one failing part leaves the others on screen', () async {
      final repo = FakePartnerHome(failWallet: JovxApiException('NETWORK_ERROR'));
      final c = PartnerHomeController(repository: repo);
      await c.load();
      expect(c.wallet.failed, isTrue);
      expect(c.wallet.failure, PartnerHomeFailure.network);
      expect(c.summary.hasValue, isTrue);
      expect(c.header.hasValue, isTrue);
      c.dispose();
    });

    test('a refused wallet read is reported as forbidden for that part only', () async {
      final repo = FakePartnerHome(failWallet: JovxApiException('FORBIDDEN', status: 403));
      final c = PartnerHomeController(repository: repo);
      await c.load();
      expect(c.wallet.failure, PartnerHomeFailure.forbidden);
      c.dispose();
    });

    test('choosing a period reads that period from the server only', () async {
      final repo = FakePartnerHome();
      final c = PartnerHomeController(repository: repo);
      await c.load();
      await c.selectDays(7);
      await c.selectDays(7);
      await c.selectDays(99);
      expect(repo.summaryCalls, [1, 7]);
      expect(c.summary.value!.days, 7);
      expect(c.summary.value!.sales, 21);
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
    test('reads the sales list a page at a time', () async {
      final repo = FakePartnerHome(recent: [for (var i = 1; i <= 25; i++) _sale(i)]);
      final c = PartnerStatsController(repository: repo);
      await c.load();
      expect(c.sales.value, hasLength(20));
      expect(c.hasMore, isTrue);
      await c.loadMore();
      expect(c.sales.value, hasLength(25));
      expect(c.hasMore, isFalse);
      c.dispose();
    });

    test('a short first page has no "more"', () async {
      final c = PartnerStatsController(repository: FakePartnerHome(recent: [_sale(1)]));
      await c.load();
      expect(c.hasMore, isFalse);
      c.dispose();
    });
  });
}
