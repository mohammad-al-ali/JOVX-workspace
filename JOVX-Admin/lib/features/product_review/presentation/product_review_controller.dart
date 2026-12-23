import 'package:flutter/foundation.dart';

import '../domain/product_review.dart';

/// The products of one review state and the decision on each. Every decision is sent, then the
/// list is read again, so the screen only shows what the server holds.
class ProductReviewController extends ChangeNotifier {
  ProductReviewController(this.repository);

  final ProductReviewRepository repository;

  ProductReviewStatus status = ProductReviewStatus.pending;
  List<ReviewProduct> items = const [];
  bool loading = false;
  ProductReviewFailure? loadFailure;

  /// Ids of the products with a decision on its way.
  final Set<String> busy = {};

  /// Counts the reads, so a slow older answer never replaces a newer one.
  int _revision = 0;
  bool _disposed = false;

  Future<void> show(ProductReviewStatus next) {
    if (next == status) return Future.value();
    status = next;
    items = const [];
    return load();
  }

  Future<void> load() async {
    final revision = ++_revision;
    loading = true;
    loadFailure = null;
    _notify();
    ProductReviewFailure? failure;
    List<ReviewProduct>? read;
    try {
      read = await repository.list(status);
    } on ProductReviewException catch (error) {
      failure = error.reason;
    } catch (_) {
      failure = ProductReviewFailure.unknown;
    }
    if (revision != _revision) return;
    if (read != null) items = read;
    loadFailure = failure;
    loading = false;
    _notify();
  }

  /// Each returns the refusal, or null when decided.
  Future<ProductReviewFailure?> approve(ReviewProduct product) =>
      _decide(product, () => repository.approve(product.id));

  Future<ProductReviewFailure?> reject(ReviewProduct product, String reason) =>
      _decide(product, () => repository.reject(product.id, reason));

  Future<ProductReviewFailure?> hide(ReviewProduct product, String reason) =>
      _decide(product, () => repository.hide(product.id, reason));

  Future<ProductReviewFailure?> _decide(ReviewProduct product, Future<void> Function() send) async {
    if (!busy.add(product.id)) return null;
    _notify();
    ProductReviewFailure? failure;
    try {
      await send();
    } on ProductReviewException catch (error) {
      failure = error.reason;
    } catch (_) {
      failure = ProductReviewFailure.unknown;
    }
    busy.remove(product.id);
    // These refusals mean the list on screen is older than the server's.
    const stale = {
      ProductReviewFailure.notPending,
      ProductReviewFailure.notApproved,
      ProductReviewFailure.notFound,
    };
    if (!_disposed && (failure == null || stale.contains(failure))) {
      await load();
      // The decision itself went through: the product has left this state even if the read failed.
      if (failure == null && loadFailure != null) {
        items = [for (final item in items) if (item.id != product.id) item];
      }
    }
    _notify();
    return failure;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
