import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'package:jovx_admin_flutter/features/partners/partners_screen.dart';
import 'package:jovx_admin_flutter/features/product_review/presentation/product_review_screen.dart';
import 'package:jovx_admin_flutter/features/shell/admin_destination_page_factory.dart';

import '../../admin_commerce_phase3_test.dart';

void main() {
  const entry = Key('open-product-review');

  Future<void> openReviews(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('partner-tools-reviews')));
    await tester.pumpAndSettle();
  }

  testWidgets('the partners page offers the product review to a catalog administrator', (tester) async {
    await showWorkspace(
      tester,
      CommerceHubScreen(
        repository: CommerceWorkspaceFixture(),
        capabilities: AdminCapabilities.forRole('admin'),
        onOpenDestination: (_) async {},
      ),
    );
    await openReviews(tester);
    expect(find.byKey(entry), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the partners page hides it without that capability', (tester) async {
    await showWorkspace(tester, PartnersScreen(repository: CommerceWorkspaceFixture()));
    await openReviews(tester);
    expect(find.byKey(const Key('open-logo-review')), findsOneWidget);
    expect(find.byKey(entry), findsNothing);
  });

  test('the old review destination opens the new screen', () {
    final page = AdminDestinationPageFactory.build(
      intent: const AdminRouteIntent(AdminDestinationId.storeReview),
      repository: CommerceWorkspaceFixture(),
      role: 'admin',
      capabilities: AdminCapabilities.forRole('admin'),
    );
    expect(page, isA<ProductReviewScreen>());
  });
}
