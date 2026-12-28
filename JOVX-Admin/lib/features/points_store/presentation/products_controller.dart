import 'dart:math';

import '../domain/points_store.dart';
import 'points_store_controller_base.dart';

/// The products list. Every change goes to the server; the list then shows
/// the server's answer.
class ProductsController extends PointsStoreController
    with PagedLoading<RewardProduct> {
  final PointsStoreRepository repository;
  ProductsController(this.repository);

  /// A change is on its way; actions wait for it.
  bool busy = false;

  @override
  Future<PointsStorePage<RewardProduct>> fetchPage(int offset) =>
      repository.products(search: search, visibility: visibility, offset: offset);

  String search = '';

  /// Only published or only hidden ones; null shows both.
  RewardVisibility? visibility;

  Future<void> setSearch(String value) {
    search = value.trim();
    return load(reset: true);
  }

  Future<void> setVisibility(RewardVisibility? value) {
    visibility = value;
    return load(reset: true);
  }

  Future<PointsStoreFailure?> setPublished(RewardProduct product, bool value) {
    if (busy) return Future.value(PointsStoreFailure.ignored);
    busy = true;
    notify();
    return guard(() async => replace(await repository.setPublished(product.id, value)))
        .whenComplete(() {
      busy = false;
      notify();
    });
  }

  /// Puts the server's version of a product in the list (a new one first).
  void replace(RewardProduct updated) {
    final known = items.any((p) => p.id == updated.id);
    items = List.unmodifiable(
      known
          ? [for (final p in items) p.id == updated.id ? updated : p]
          : [updated, ...items],
    );
    if (!known) total += 1;
    notify();
  }
}

/// Creates or edits one product. The stock is the final number the
/// administration typed; [expectedStock] is what the screen showed when it
/// opened, and the server refuses the save if reservations changed it.
class ProductEditorController extends PointsStoreController {
  final PointsStoreRepository repository;

  /// The product being edited; null while creating.
  RewardProduct? product;
  late int expectedStock = product?.stock ?? 0;
  bool saving = false;
  String? _requestId;

  ProductEditorController(this.repository, {this.product});

  bool get editing => product != null;

  /// True once a creation with [_requestId] has been sent: the server may
  /// have saved it even when the answer was lost.
  bool _createSent = false;

  /// The result of a save: the saved product, the refusal, or both when the
  /// product was saved but its picture was not.
  Future<ProductSaveResult> save(
    RewardProductDraft draft, {
    required bool published,
    String? imagePath,
  }) async {
    if (saving) {
      return const ProductSaveResult(failure: PointsStoreFailure.ignored);
    }
    saving = true;
    notify();
    RewardProduct? saved;
    PointsStoreFailure? failure;
    PointsStoreFailure? imageFailure;
    var stockReloaded = false;
    try {
      failure = await guard(() async {
        final current = product;
        if (current != null) {
          saved = await repository.updateProduct(
            current.id,
            draft,
            expectedStock: expectedStock,
          );
          return;
        }
        final retry = _createSent;
        _createSent = true;
        var created = await repository.createProduct(
          draft,
          published: published,
          requestId: _requestId ??= _uuid(),
        );
        saved = created;
        if (retry) {
          // The server answers a repeated request id with the product first
          // created, whatever the new body says: bring it to the draft.
          if (!_sameFields(created, draft)) {
            created = await repository.updateProduct(
              created.id,
              draft,
              expectedStock: created.stock,
            );
            saved = created;
          }
          if (created.published != published) {
            saved = await repository.setPublished(created.id, published);
          }
        }
      });
      if (failure == PointsStoreFailure.stockChanged) {
        stockReloaded = await _reloadStock();
      }
      final target = saved;
      if (failure == null && target != null && imagePath != null) {
        imageFailure = await guard(
          () async => saved = await repository.uploadImage(target.id, imagePath),
        );
      }
      final result = saved;
      if (result != null) {
        product = result;
        expectedStock = result.stock;
      }
      return ProductSaveResult(
        product: result,
        failure: failure,
        imageFailure: imageFailure,
        stockReloaded: stockReloaded,
      );
    } finally {
      saving = false;
      notify();
    }
  }

  static bool _sameFields(RewardProduct p, RewardProductDraft d) =>
      p.name == d.name &&
      (p.description ?? '') == (d.description ?? '') &&
      p.pointsPrice == d.pointsPrice &&
      p.stock == d.stock &&
      p.pickupPlace == d.pickupPlace &&
      p.pickupMonths == d.pickupMonths;

  /// Reloads the product; true when the server's current stock is now known.
  Future<bool> _reloadStock() async {
    final current = product;
    if (current == null) return false;
    final failure = await guard(() async {
      final fresh = await repository.product(current.id);
      product = fresh;
      expectedStock = fresh.stock;
    });
    return failure == null;
  }

  static final _random = Random.secure();

  /// A random (version 4) UUID.
  static String _uuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

class ProductSaveResult {
  final RewardProduct? product;
  final PointsStoreFailure? failure;

  /// Set when the product was saved but its picture was refused.
  final PointsStoreFailure? imageFailure;

  /// After a stock conflict: the current stock was read again.
  final bool stockReloaded;

  const ProductSaveResult({
    this.product,
    this.failure,
    this.imageFailure,
    this.stockReloaded = false,
  });

  bool get ok => failure == null && imageFailure == null && product != null;
}
