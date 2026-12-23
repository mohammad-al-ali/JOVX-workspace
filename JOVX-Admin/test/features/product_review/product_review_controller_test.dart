import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/product_review/domain/product_review.dart';
import 'package:jovx_admin_flutter/features/product_review/presentation/product_review_controller.dart';

import '../../support/fake_product_review.dart';

void main() {
  ProductReviewController controllerFor(FakeProductReview repo) {
    final controller = ProductReviewController(repo);
    addTearDown(controller.dispose);
    return controller;
  }

  test('reads the waiting products first, then the state asked for', () async {
    final repo = FakeProductReview([
      reviewProductRow('a'),
      reviewProductRow('b', status: ProductReviewStatus.approved),
    ]);
    final controller = controllerFor(repo);
    await controller.load();
    expect(controller.items.map((p) => p.id), ['a']);
    await controller.show(ProductReviewStatus.approved);
    expect(controller.items.map((p) => p.id), ['b']);
    await controller.show(ProductReviewStatus.approved);
    expect(repo.lists, [ProductReviewStatus.pending, ProductReviewStatus.approved]);
  });

  test('a late answer for a state no longer shown is ignored', () async {
    final late = Completer<List<ReviewProduct>>();
    final repo = FakeProductReview([reviewProductRow('b', status: ProductReviewStatus.hidden)])
      ..delayed = late;
    final controller = controllerFor(repo);
    final first = controller.load();
    await controller.show(ProductReviewStatus.hidden);
    late.complete([reviewProductRow('old')]);
    await first;
    expect(controller.items.map((p) => p.id), ['b']);
    expect(controller.loading, isFalse);
  });

  test('a decision is sent and the list read again', () async {
    final repo = FakeProductReview([reviewProductRow('a'), reviewProductRow('b')]);
    final controller = controllerFor(repo);
    await controller.load();
    expect(await controller.approve(controller.items.first), isNull);
    expect(repo.approved, ['a']);
    expect(repo.lists, hasLength(2));
    expect(controller.items.map((p) => p.id), ['b']);
    expect(controller.busy, isEmpty);
  });

  test('a decided product leaves the list even if the read after it fails', () async {
    final repo = FakeProductReview([reviewProductRow('a'), reviewProductRow('b')]);
    final controller = controllerFor(repo);
    await controller.load();
    repo.loadFails = ProductReviewFailure.network;
    expect(await controller.reject(controller.items.first, 'سبب'), isNull);
    expect(controller.items.map((p) => p.id), ['b']);
    expect(controller.loadFailure, ProductReviewFailure.network);
  });

  test('a refusal that means the list is old reads it again; others leave it', () async {
    final repo = FakeProductReview([reviewProductRow('a')]);
    final controller = controllerFor(repo);
    await controller.load();
    repo.decideFails = ProductReviewFailure.forbidden;
    expect(await controller.approve(controller.items.first), ProductReviewFailure.forbidden);
    expect(repo.lists, hasLength(1));
    repo.decideFails = ProductReviewFailure.notPending;
    repo.products = [];
    expect(await controller.approve(controller.items.first), ProductReviewFailure.notPending);
    expect(repo.lists, hasLength(2));
    expect(controller.items, isEmpty);
  });
}
