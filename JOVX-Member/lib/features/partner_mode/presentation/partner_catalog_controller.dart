import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_partner_catalog_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_catalog_repository.dart';
import 'partner_home_controller.dart';

/// The Arabic sentence for what the server (or the network) answered to a product change.
String partnerCatalogErrorText(Object error) {
  if (error is JovxApiException) {
    final known = JovxPartnerCatalogStrings.errors[error.code];
    if (known != null) return known;
    if (error.status == 403) return JovxPartnerCatalogStrings.errors['FORBIDDEN']!;
    if (error.status == 413) return JovxPartnerCatalogStrings.errors['IMAGE_TOO_LARGE']!;
  }
  return JovxPartnerCatalogStrings.unknownError;
}

/// What the products tab shows: the store and its products as the server returned them.
final class PartnerCatalogData {
  const PartnerCatalogData({required this.store, required this.products});

  /// Null when the account has no store.
  final PartnerCatalogStore? store;
  final List<PartnerProduct> products;
}

/// State of the products tab. Every change is sent to the server and its answer replaces
/// the product on screen; nothing is computed here.
class PartnerCatalogController extends ChangeNotifier {
  PartnerCatalogController({required this.repository});

  final PartnerCatalogRepository repository;

  PartnerSection<PartnerCatalogData> data = const PartnerSection.loading();
  bool _disposed = false;

  Future<void> load() async {
    data = PartnerSection.loading(data.value);
    _notify();
    try {
      final store = await repository.store();
      final products = store == null ? const <PartnerProduct>[] : await repository.products(store.id);
      data = PartnerSection.ready(PartnerCatalogData(store: store, products: products));
    } catch (error) {
      data = PartnerSection.failed(partnerHomeFailureOf(error), data.value);
    }
    _notify();
  }

  /// The server's member price and points for what the partner typed, for the form's preview.
  Future<PartnerProductQuote> quote({required int price, int? memberPrice, int? points}) =>
      repository.quote(price: price, memberPrice: memberPrice, points: points);

  void _put(PartnerProduct product) {
    final current = data.value;
    if (current == null) return;
    final exists = current.products.any((p) => p.id == product.id);
    data = PartnerSection.ready(
      PartnerCatalogData(
        store: current.store,
        products: exists
            ? [for (final p in current.products) p.id == product.id ? product : p]
            : [...current.products, product],
      ),
    );
    _notify();
  }

  /// Each of these throws the server's refusal so the caller can show it.
  Future<PartnerProduct> create(String requestId, PartnerProductDraft draft) async {
    final product = await repository.create(data.value!.store!.id, requestId, draft);
    _put(product);
    return product;
  }

  Future<PartnerProduct> update(PartnerProduct before, PartnerProductDraft draft) async {
    final product = await repository.update(before.id, before.version, draft);
    _put(product);
    return product;
  }

  Future<void> setStock(String productId, int stock) async => _put(await repository.setStock(productId, stock));

  Future<void> setPublished(String productId, bool published) async =>
      _put(await repository.setPublished(productId, published));

  Future<PartnerProduct> addImage(String productId, String filePath) async {
    final product = await repository.addImage(productId, filePath);
    _put(product);
    return product;
  }

  Future<PartnerProduct> removeImage(String productId, String imageId) async {
    final product = await repository.removeImage(productId, imageId);
    _put(product);
    return product;
  }

  Future<void> delete(String productId) async {
    await repository.delete(productId);
    final current = data.value;
    if (current == null) return;
    data = PartnerSection.ready(
      PartnerCatalogData(store: current.store, products: [for (final p in current.products) if (p.id != productId) p]),
    );
    _notify();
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
