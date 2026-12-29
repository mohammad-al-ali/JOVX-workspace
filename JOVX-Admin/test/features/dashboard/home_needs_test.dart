import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_needs.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_needs_controller.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_task_strings.dart';
import 'package:jovx_admin_flutter/features/partner_logo_review/domain/partner_logo_review.dart';
import 'package:jovx_admin_flutter/features/partner_logo_review/partner_logo_review_providers.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/partner_wallets_providers.dart';
import 'package:jovx_admin_flutter/features/product_review/domain/product_review.dart';
import 'package:jovx_admin_flutter/features/product_review/product_review_providers.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/presentation/renewal_request_providers.dart';
import 'package:jovx_admin_flutter/features/support/support_providers.dart';

import '../../support/fake_product_review.dart';
import '../../support/fake_renewal_requests.dart';
import '../partner_wallets/partner_wallets_fakes.dart';
import '../support/support_fakes.dart';

class _Logos implements LogoReviewRepository {
  @override
  Future<List<PendingLogo>> pending() async => const [];
  @override
  Future<void> approve(String partnerId, String storeId) async {}
  @override
  Future<void> reject(String partnerId, String storeId, String reason) async {}
}

void main() {
  late FakeProductReview products;
  late FakeAdminSupportRepository support;
  late DateTime now;

  setUp(() {
    products = FakeProductReview([reviewProductRow('a'), reviewProductRow('b')]);
    support = FakeAdminSupportRepository();
    now = DateTime(2026, 12, 25);
  });

  HomeNeedsController controller({String role = 'super_admin'}) =>
      HomeNeedsController(
        capabilities: AdminCapabilities.forRole(role),
        products: () => products,
        logos: _Logos.new,
        renewals: FakeRenewalRequests.new,
        wallets: FakePartnerWallets.new,
        support: () => support,
        clock: () => now,
      );

  test('each kind of waiting work is counted', () async {
    final c = controller();
    await c.refresh();
    expect(c.counts[HomeNeed.products], (count: 2, more: false));
    expect(c.counts[HomeNeed.logos], (count: 0, more: false));
    expect(c.failed, isEmpty);
    expect(support.calls, ['list:WAITING_SUPPORT']);
    c.dispose();
  });

  test('a failed read keeps its last count and the other counts', () async {
    final c = controller();
    await c.refresh();
    products.loadFails = ProductReviewFailure.network;
    await c.refresh();
    expect(c.failed, {HomeNeed.products});
    expect(c.counts[HomeNeed.products]?.count, 2);
    expect(c.counts[HomeNeed.renewals]?.count, 0);
    c.dispose();
  });

  test('the quiet refresh reads at most once a minute', () async {
    final c = controller();
    await c.refresh();
    await c.refresh(force: false);
    expect(products.lists, hasLength(1));
    now = now.add(const Duration(seconds: 61));
    await c.refresh(force: false);
    expect(products.lists, hasLength(2));
    c.dispose();
  });

  test('an account is asked only about what it may do', () async {
    final c = controller(role: 'support');
    await c.refresh();
    expect(c.needs, isNot(contains(HomeNeed.products)));
    expect(products.lists, isEmpty);
    c.dispose();
  });

  testWidgets('a tile shows its count and opens its screen', (tester) async {
    final opened = <AdminDestinationId>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productReviewRepositoryProvider.overrideWithValue(products),
          logoReviewRepositoryProvider.overrideWithValue(_Logos()),
          renewalRequestRepositoryProvider.overrideWithValue(
            FakeRenewalRequests(),
          ),
          adminSupportRepositoryProvider.overrideWithValue(support),
          partnerWalletRepositoryProvider.overrideWithValue(
            FakePartnerWallets(),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: HomeNeeds(
              capabilities: AdminCapabilities.forRole('super_admin'),
              onOpen: (intent) async => opened.add(intent.destination),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(HomeTaskStrings.waiting(2)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-need-products')));
    await tester.pumpAndSettle();
    expect(opened, [AdminDestinationId.storeReview]);
  });
}
