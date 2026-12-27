import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/access/admin_feature_visibility.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/dashboard/commerce_home_tasks.dart';
import 'package:jovx_admin_flutter/features/product_review/domain/product_review.dart';
import 'package:jovx_admin_flutter/features/product_review/product_review_providers.dart';
import 'support/fake_product_review.dart';

FakeProductReview waiting() =>
    FakeProductReview([reviewProductRow('shawarma', name: 'لفة شاورما', storeName: 'مطعم كرم')]);

class TasksRepo implements AdminRepository {
  bool failInventory = false;
  int inventoryReads = 0;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<Map<String, dynamic>> inventory({String section = 'all'}) async {
    inventoryReads++;
    if (failInventory) throw StateError('offline');
    return {'products': [
      {'status': 'published', 'stock_qty': 0},
      {'status': 'draft', 'stock_qty': 0},
      {'status': 'published', 'stock_qty': 0, 'specs': {'reward_only': true}},
    ]};
  }
}
void main() {
  test('tasks are independent and exclude completed records and points stock', () async {
    final repo = TasksRepo()..failInventory = true;
    final reviews = waiting();
    final c = CommerceTasksController(repo, AdminCapabilities.forRole('super_admin'), productReview: () => reviews);
    addTearDown(c.dispose);
    await c.refresh();
    expect(c.reviews.single['name'], 'لفة شاورما');
    expect(c.errors.containsKey(CommerceTaskSource.inventory), isTrue);
    await c.refresh();
    expect(reviews.lists, hasLength(1));
    expect(repo.inventoryReads, 1);
    repo.failInventory = false;
    await c.refresh(force: true);
    expect(reviews.lists, hasLength(2));
    expect(c.emptyStock, 1);
    expect(c.errors, isEmpty);
    // Hidden rewards are not read (the fixture has no such calls).
    expect(c.sources, {CommerceTaskSource.review, CommerceTaskSource.inventory});
  }, skip: !AdminFeatureVisibility.generalStore);
  test('review tasks are cached and report their failure; hidden stock is not read', () async {
    final repo = TasksRepo();
    final reviews = waiting()..loadFails = ProductReviewFailure.network;
    final c = CommerceTasksController(repo, AdminCapabilities.forRole('super_admin'), productReview: () => reviews);
    addTearDown(c.dispose);
    await c.refresh();
    expect(c.errors.containsKey(CommerceTaskSource.review), isTrue);
    expect(c.reviews, isEmpty);
    await c.refresh();
    expect(reviews.lists, hasLength(1));
    reviews.loadFails = null;
    await c.refresh(force: true);
    expect(reviews.lists, hasLength(2));
    expect(c.reviews.single['name'], 'لفة شاورما');
    expect(c.errors, isEmpty);
    expect(c.sources, {CommerceTaskSource.review});
    expect(repo.inventoryReads, 0);
  }, skip: AdminFeatureVisibility.generalStore);
  testWidgets('pending partner product appears and refreshes after review route', (t) async {
    final repo = TasksRepo();
    final reviews = waiting();
    AdminRouteIntent? opened;
    await t.pumpWidget(ProviderScope(
      overrides: [productReviewRepositoryProvider.overrideWithValue(reviews)],
      child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: CommerceHomeTasks(
        repository: repo, capabilities: AdminCapabilities.forRole('super_admin'),
        onOpen: (intent) async { opened = intent; reviews.products = []; },
      )))),
    ));
    await t.pumpAndSettle();
    expect(find.text('لفة شاورما'), findsOneWidget);
    expect(find.text('مطعم كرم'), findsOneWidget);
    await t.tap(find.text('لفة شاورما'));
    await t.pumpAndSettle();
    expect(opened!.destination, AdminDestinationId.storeReview);
    expect(opened!.payload['store_section'], 'general');
    expect(find.text('لفة شاورما'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
