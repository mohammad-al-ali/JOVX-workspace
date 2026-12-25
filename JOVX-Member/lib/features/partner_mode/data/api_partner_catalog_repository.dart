import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../member/data/member_repository.dart' show memberImageUrl;
import '../domain/partner_catalog_repository.dart';

/// [PartnerCatalogRepository] on the Spring API with the partner's session:
/// `/partner/sales/context` (the account's store), `/partner/catalog/categories`,
/// `/partner/stores/{id}/products` and `/partner/products/{id}` with its stock, published
/// switch and images.
final class ApiPartnerCatalogRepository implements PartnerCatalogRepository {
  ApiPartnerCatalogRepository({spring.JovxApi? api}) : _injectedApi = api;

  final spring.JovxApi? _injectedApi;

  spring.JovxApi get _api => _injectedApi ?? appContainer.read(partnerJovxApiProvider);

  spring.CatalogControllerClient get _catalog => _api.catalogController;

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerProductQuote> quote({required int price, int? memberPrice, int? points}) => _call(() async {
    final q = await _catalog.quote(
      body: spring.QuoteRequest(priceAmount: price, memberPriceAmount: memberPrice, points: points),
    );
    return PartnerProductQuote(
      memberPrice: q.memberPriceAmount ?? price,
      discountPercent: q.discountPercent ?? 0,
      minimumPoints: q.minimumPoints ?? 0,
      points: q.points ?? 0,
      memberPoints: q.memberPoints,
    );
  });

  @override
  Future<PartnerCatalogStore?> store() => _call(() async {
    final context = await _api.salesController.context();
    final stores = context.stores ?? const [];
    if (stores.isEmpty) return null;
    final s = stores.first;
    return PartnerCatalogStore(s.id ?? '', (s.name ?? '').trim());
  });

  @override
  Future<List<PartnerCatalogCategory>> categories() => _call(
    () async => [
      for (final c in await _catalog.partnerCategories()) PartnerCatalogCategory(c.id ?? '', (c.name ?? '').trim()),
    ],
  );

  @override
  Future<List<PartnerProduct>> products(String storeId) =>
      _call(() async => [for (final p in await _catalog.products(storeId: storeId)) productFromView(p)]);

  static spring.ProductRequest _request(PartnerProductDraft d) => spring.ProductRequest(
    categoryId: d.categoryId,
    name: d.name.trim(),
    description: d.description.trim().isEmpty ? null : d.description.trim(),
    priceAmount: d.price,
    memberPriceAmount: d.memberPrice,
    points: d.points,
    stockTracked: d.stockTracked,
    stock: d.stockTracked ? (d.stock ?? 0) : null,
  );

  @override
  Future<PartnerProduct> create(String storeId, String requestId, PartnerProductDraft draft) => _call(
    () async => productFromView(
      await _catalog.create(
        storeId: storeId,
        body: spring.CreateProductRequest(requestId: requestId, product: _request(draft)),
      ),
    ),
  );

  @override
  Future<PartnerProduct> update(String productId, int expectedVersion, PartnerProductDraft draft) => _call(
    () async => productFromView(
      await _catalog.update(
        productId: productId,
        body: spring.UpdateProductRequest(expectedVersion: expectedVersion, product: _request(draft)),
      ),
    ),
  );

  @override
  Future<PartnerProduct> setStock(String productId, int stock) => _call(
    () async => productFromView(await _catalog.stock(productId: productId, body: spring.StockRequest(stock: stock))),
  );

  @override
  Future<PartnerProduct> setPublished(String productId, bool published) => _call(
    () async => productFromView(
      await _catalog.published(productId: productId, body: spring.PublishedRequest(published: published)),
    ),
  );

  @override
  Future<void> delete(String productId) => _call(() => _catalog.delete(productId: productId));

  @override
  Future<PartnerProduct> addImage(String productId, String filePath) => _call(
    () async => productFromView(
      await _catalog.addImage(
        productId: productId,
        body: FormData.fromMap({'file': await MultipartFile.fromFile(filePath)}),
      ),
    ),
  );

  @override
  Future<PartnerProduct> removeImage(String productId, String imageId) =>
      _call(() async => productFromView(await _catalog.removeImage(productId: productId, imageId: imageId)));
}

PartnerProduct productFromView(spring.ProductView p, {String? baseUrl}) {
  final status = p.reviewStatus;
  return PartnerProduct(
    id: p.id ?? '',
    name: (p.name ?? '').trim(),
    description: (p.description ?? '').trim(),
    categoryId: p.categoryId ?? '',
    categoryName: (p.categoryName ?? '').trim(),
    price: p.priceAmount ?? 0,
    memberPrice: p.memberPriceAmount ?? 0,
    customMemberPrice: p.customMemberPrice ?? false,
    points: p.points ?? 0,
    memberPoints: p.memberPoints ?? p.points ?? 0,
    minimumPoints: p.minimumPoints ?? 0,
    stockTracked: p.stockTracked ?? false,
    stock: p.stock,
    review: status is spring.ProductViewReviewStatusKnown
        ? switch (status.value) {
            spring.ProductViewReviewStatusValue.approved => PartnerReviewStatus.approved,
            spring.ProductViewReviewStatusValue.rejected => PartnerReviewStatus.rejected,
            spring.ProductViewReviewStatusValue.hidden => PartnerReviewStatus.hidden,
            spring.ProductViewReviewStatusValue.pending => PartnerReviewStatus.pending,
          }
        : PartnerReviewStatus.pending,
    reviewReason: (p.reviewReason ?? '').trim(),
    published: p.published ?? false,
    visibleToMembers: p.visibleToMembers ?? false,
    version: p.version ?? 0,
    images: [
      for (final i in p.images ?? const <spring.ImageView>[])
        if ((i.url ?? '').trim().isNotEmpty)
          PartnerProductImage(id: i.id ?? '', position: i.position ?? 0, url: memberImageUrl(i.url, baseUrl: baseUrl)),
    ]..sort((a, b) => a.position.compareTo(b.position)),
  );
}
