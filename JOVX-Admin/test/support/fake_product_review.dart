import 'dart:async';

import 'package:jovx_admin_flutter/features/product_review/domain/product_review.dart';

ReviewProduct reviewProductRow(
  String id, {
  String name = '',
  String storeName = '',
  ProductReviewStatus status = ProductReviewStatus.pending,
  String reason = '',
}) => ReviewProduct(
  id: id,
  name: name.isEmpty ? 'منتج $id' : name,
  storeName: storeName,
  priceAmount: 40000,
  memberPriceAmount: 34000,
  points: 40,
  memberPoints: 40,
  status: status,
  reviewReason: reason,
);

/// Holds the products in memory; a decision moves the product to its new state.
class FakeProductReview implements ProductReviewRepository {
  FakeProductReview([List<ReviewProduct> products = const []]) : products = [...products];

  List<ReviewProduct> products;
  ProductReviewFailure? loadFails;
  ProductReviewFailure? decideFails;

  /// Completes a read by hand, for answers that arrive late.
  Completer<List<ReviewProduct>>? delayed;
  final lists = <ProductReviewStatus>[];
  final approved = <String>[];
  final rejected = <(String, String)>[];
  final hidden = <(String, String)>[];

  @override
  Future<List<ReviewProduct>> list(ProductReviewStatus status) async {
    lists.add(status);
    final waiting = delayed;
    if (waiting != null) {
      delayed = null;
      return waiting.future;
    }
    if (loadFails != null) throw ProductReviewException(loadFails!);
    return [for (final product in products) if (product.status == status) product];
  }

  void _decide(String id) {
    if (decideFails != null) throw ProductReviewException(decideFails!);
    products = [for (final product in products) if (product.id != id) product];
  }

  @override
  Future<void> approve(String productId) async {
    _decide(productId);
    approved.add(productId);
  }

  @override
  Future<void> reject(String productId, String reason) async {
    _decide(productId);
    rejected.add((productId, reason));
  }

  @override
  Future<void> hide(String productId, String reason) async {
    _decide(productId);
    hidden.add((productId, reason));
  }
}
