import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/config/api_config.dart';
import '../../../core/localization/jovx_partner_auth_strings.dart';
import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/partner_home_repository.dart';
import '../domain/partner_sales_repository.dart';

/// [PartnerSalesRepository] on the Spring API with the partner's session:
/// `/partner/sales/context`, `/scans`, `/stores/{id}/products`, `/sales`,
/// `/sales/{id}` and `/sales/{id}/cancellation`.
final class ApiPartnerSalesRepository implements PartnerSalesRepository {
  ApiPartnerSalesRepository({spring.JovxApi? api}) : _injectedApi = api;

  final spring.JovxApi? _injectedApi;

  spring.JovxApi get _api => _injectedApi ?? appContainer.read(partnerJovxApiProvider);

  spring.SalesControllerClient get _sales => _api.salesController;

  @override
  Future<PartnerSellContext> context() async {
    try {
      final c = await _sales.context();
      return PartnerSellContext(
        partnerName: (c.partnerName ?? '').trim(),
        partnerActive: c.partnerActive ?? false,
        minimumDiscountPercent: c.minimumDiscountPercent ?? 0,
        stores: [
          for (final s in c.stores ?? const <spring.StoreOption>[])
            PartnerSellStore(id: s.id ?? '', name: (s.name ?? '').trim(), active: s.active ?? false),
        ],
        canScan: c.can?.scan ?? false,
        canSellProducts: c.can?.sellProducts ?? false,
        canSellFree: c.can?.freeSale ?? false,
        pointsPercent: c.pointsPercent,
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerMemberScan> scan({required String storeId, required String code}) async {
    try {
      final s = await _sales.scan(
        body: spring.ScanRequest(storeId: storeId, code: code.trim()),
      );
      final name = (s.member?.name ?? '').trim();
      return PartnerMemberScan(
        scanId: s.scanId ?? '',
        storeId: s.storeId ?? storeId,
        expiresAt: s.expiresAt ?? DateTime.now(),
        memberName: name.isEmpty ? JovxPartnerAuthStrings.defaultMemberName : name,
        memberNumber: (s.member?.memberNumber ?? '').trim(),
        maskedCard: (s.member?.maskedCard ?? '').trim(),
        minimumDiscountPercent: s.minimumDiscountPercent ?? 0,
        cart: [
          for (final line in s.cart ?? const <spring.CartLineView>[])
            PartnerCartLine(
              productId: line.productId ?? '',
              name: (line.name ?? '').trim(),
              quantity: line.quantity ?? 0,
              available: line.available ?? false,
            ),
        ],
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<List<PartnerSellableProduct>> products(String storeId) async {
    try {
      final list = await _sales.products1(storeId: storeId);
      return [
        for (final p in list)
          PartnerSellableProduct(
            id: p.id ?? '',
            name: (p.name ?? '').trim(),
            price: p.priceAmount ?? 0,
            memberPrice: p.memberPrice ?? p.priceAmount ?? 0,
            points: p.points ?? 0,
            stock: p.stock,
            outOfStock: p.outOfStock ?? false,
            imageUrl: _pictureUrl(p.coverImageUrl),
          ),
      ];
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerSaleItem> sellInvoice({
    required String requestId,
    required String scanId,
    required Map<String, int> quantities,
    Map<String, PartnerProductTerms> terms = const {},
    List<PartnerFreeLine> freeLines = const [],
  }) => _sell(
    spring.SaleRequest(
      requestId: requestId,
      scanId: scanId,
      kind: spring.SaleRequestKind.products,
      lines: quantities.isEmpty
          ? null
          : [
              for (final e in quantities.entries)
                spring.LineRequest(
                  productId: e.key,
                  quantity: e.value,
                  memberPrice: terms[e.key]?.memberPrice,
                  points: terms[e.key]?.points,
                ),
            ],
      freeLines: freeLines.isEmpty
          ? null
          : [
              for (final f in freeLines)
                spring.FreeLineRequest(
                  name: f.name,
                  grossAmount: f.gross,
                  discountPercent: f.discountPercent,
                  points: f.points,
                ),
            ],
    ),
  );

  Future<PartnerSaleItem> _sell(spring.SaleRequest body) async {
    try {
      return itemFromSaleView(await _sales.sell(body: body));
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerSaleItem> receipt(String saleId) async {
    try {
      return itemFromSaleView(await _sales.receipt(saleId: saleId));
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerSaleItem> requestCancellation(String saleId, {String? reason}) async {
    try {
      final text = reason?.trim();
      return itemFromSaleView(
        await _sales.requestCancellation(
          saleId: saleId,
          body: text == null || text.isEmpty ? null : spring.CancelRequest2(reason: text),
        ),
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }
}

/// A sale as the server returns it, shaped for the screens.
PartnerSaleItem itemFromSaleView(spring.SaleView sale) {
  final status = sale.status;
  final cancelled = status is spring.SaleViewStatusKnown && status.value == spring.SaleViewStatusValue.cancelled;
  final kind = sale.kind;
  final cancellation = sale.cancellation?.status;
  final name = (sale.member?.name ?? '').trim();
  return PartnerSaleItem(
    id: sale.id ?? '',
    memberName: name.isEmpty ? JovxPartnerAuthStrings.defaultMemberName : name,
    storeName: sale.storeName ?? '',
    net: sale.netAmount ?? 0,
    points: sale.points ?? 0,
    cancelled: cancelled,
    createdAt: sale.createdAt,
    gross: sale.grossAmount ?? 0,
    discount: sale.discountAmount ?? 0,
    discountPercent: sale.discountPercent,
    sellerName: (sale.sellerName ?? '').trim(),
    memberNumber: (sale.member?.memberNumber ?? '').trim(),
    lines: [
      for (final l in sale.lines ?? const <spring.LineView>[])
        PartnerSaleLine(
          name: (l.name ?? '').trim(),
          quantity: l.quantity ?? 0,
          net: l.lineNet ?? 0,
          points: l.linePoints ?? 0,
        ),
    ],
    stockWarnings: [
      for (final w in sale.stockWarnings ?? const <spring.StockWarning>[])
        PartnerStockWarning(name: (w.name ?? '').trim(), requested: w.requested ?? 0, available: w.available ?? 0),
    ],
    free: kind is spring.SaleViewKindKnown && kind.value == spring.SaleViewKindValue.free,
    cancellation: switch (cancellation is spring.CancellationViewStatusKnown ? cancellation.value : null) {
      spring.CancellationViewStatusValue.pending => PartnerCancellationState.pending,
      spring.CancellationViewStatusValue.accepted => PartnerCancellationState.accepted,
      spring.CancellationViewStatusValue.rejected => PartnerCancellationState.rejected,
      spring.CancellationViewStatusValue.expired => PartnerCancellationState.expired,
      null => PartnerCancellationState.none,
    },
  );
}

/// Local image storage answers a path on the API server; the live one a full address.
String? _pictureUrl(String? url) {
  final value = url?.trim() ?? '';
  if (value.isEmpty) return null;
  return value.startsWith('/') ? '${ApiConfig.baseUrl}$value' : value;
}
