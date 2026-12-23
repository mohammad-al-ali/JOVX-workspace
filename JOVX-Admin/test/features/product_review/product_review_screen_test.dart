import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/product_review/domain/product_review.dart';
import 'package:jovx_admin_flutter/features/product_review/presentation/product_review_screen.dart';
import 'package:jovx_admin_flutter/features/product_review/presentation/product_review_strings.dart';

import '../../support/fake_product_review.dart';

void main() {
  Future<FakeProductReview> open(WidgetTester tester, FakeProductReview repo) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Directionality(textDirection: TextDirection.rtl, child: ProductReviewScreen(repository: repo)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('lists what the server holds; approving asks first, then removes it', (tester) async {
    final repo = await open(
      tester,
      FakeProductReview([reviewProductRow('a', name: 'قهوة', storeName: 'الأمل')]),
    );
    expect(find.text('قهوة'), findsOneWidget);
    expect(find.text(ProductReviewStrings.store('الأمل')), findsOneWidget);
    expect(find.text(ProductReviewStrings.price('40,000 ل.س')), findsOneWidget);
    expect(find.text(ProductReviewStrings.memberPrice('34,000 ل.س', custom: false)), findsOneWidget);
    expect(find.text(ProductReviewStrings.noImage), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('product-approve-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ProductReviewStrings.cancel));
    await tester.pumpAndSettle();
    expect(repo.approved, isEmpty);

    await tester.tap(find.byKey(const ValueKey('product-approve-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ProductReviewStrings.confirmApprove));
    await tester.pumpAndSettle();
    expect(repo.approved, ['a']);
    expect(find.text('قهوة'), findsNothing);
    expect(find.text(ProductReviewStrings.empty(ProductReviewStatus.pending)), findsOneWidget);
    expect(find.text(ProductReviewStrings.approved), findsOneWidget);
  });

  testWidgets('a refusal needs a reason of at most 500 characters', (tester) async {
    final repo = await open(tester, FakeProductReview([reviewProductRow('a')]));
    await tester.tap(find.byKey(const ValueKey('product-reject-a')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byKey(const Key('product-reason-field'))).maxLength,
      productReviewReasonMax,
    );
    await tester.enterText(find.byKey(const Key('product-reason-field')), '   ');
    await tester.tap(find.byKey(const Key('product-reason-confirm')));
    await tester.pumpAndSettle();
    expect(find.text(ProductReviewStrings.reasonRequired), findsOneWidget);
    expect(repo.rejected, isEmpty);

    await tester.enterText(find.byKey(const Key('product-reason-field')), 'الصورة غير واضحة');
    await tester.tap(find.byKey(const Key('product-reason-confirm')));
    await tester.pumpAndSettle();
    expect(repo.rejected, [('a', 'الصورة غير واضحة')]);
    expect(find.text(ProductReviewStrings.rejected), findsOneWidget);
  });

  testWidgets('hiding an accepted product sends its reason; cancelling sends nothing', (tester) async {
    final repo = await open(
      tester,
      FakeProductReview([reviewProductRow('a', status: ProductReviewStatus.approved)]),
    );
    await tester.tap(find.byKey(const ValueKey('product-filter-approved')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('product-approve-a')), findsNothing, reason: 'already accepted');

    await tester.tap(find.byKey(const ValueKey('product-hide-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ProductReviewStrings.cancel));
    await tester.pumpAndSettle();
    expect(repo.hidden, isEmpty);

    await tester.tap(find.byKey(const ValueKey('product-hide-a')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('product-reason-field')), 'مخالف');
    await tester.tap(find.byKey(const Key('product-reason-confirm')));
    await tester.pumpAndSettle();
    expect(repo.hidden, [('a', 'مخالف')]);
    expect(find.text(ProductReviewStrings.empty(ProductReviewStatus.approved)), findsOneWidget);
  });

  testWidgets('a refused product shows its reason and offers no action', (tester) async {
    await open(
      tester,
      FakeProductReview([reviewProductRow('a', status: ProductReviewStatus.rejected, reason: 'صورة')]),
    );
    // The chips scroll sideways; the last ones start off screen on a narrow phone.
    await tester.ensureVisible(find.byKey(const ValueKey('product-filter-rejected')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('product-filter-rejected')));
    await tester.pumpAndSettle();
    expect(find.text(ProductReviewStrings.reason('صورة')), findsOneWidget);
    for (final action in ['approve', 'reject', 'hide']) {
      expect(find.byKey(ValueKey('product-$action-a')), findsNothing);
    }
  });

  testWidgets('shows the server\'s refusal when someone else decided first', (tester) async {
    final repo = await open(tester, FakeProductReview([reviewProductRow('a')]));
    expect(find.byKey(const ValueKey('product-hide-a')), findsNothing);
    repo.decideFails = ProductReviewFailure.notPending;
    await tester.tap(find.byKey(const ValueKey('product-approve-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ProductReviewStrings.confirmApprove));
    await tester.pumpAndSettle();
    expect(find.text(ProductReviewStrings.decideFailure(ProductReviewFailure.notPending)), findsOneWidget);
  });

  testWidgets('a failed read says why and offers a retry; nothing waiting says so', (tester) async {
    final repo = FakeProductReview()..loadFails = ProductReviewFailure.network;
    await open(tester, repo);
    expect(find.text(ProductReviewStrings.loadFailure(ProductReviewFailure.network)), findsOneWidget);
    repo.loadFails = null;
    await tester.tap(find.byKey(const Key('product-review-retry')));
    await tester.pumpAndSettle();
    expect(find.text(ProductReviewStrings.empty(ProductReviewStatus.pending)), findsOneWidget);
  });
}
