import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../../partners/domain/partner_experience_utils.dart' show normalizePartnerSearch;
import '../domain/partner_home_repository.dart';
import '../domain/partner_product_pricing.dart';
import '../domain/partner_sales_repository.dart';

/// The Arabic sentence for what the server (or the network) answered.
String partnerSaleErrorText(Object error) {
  if (error is JovxApiException) {
    final known = JovxPartnerSalesStrings.errors[error.code];
    if (known != null) return known;
    if (error.status == 403) return JovxPartnerSalesStrings.forbidden;
  }
  return JovxPartnerSalesStrings.unknownError;
}

/// A random version-4 id, made once per invoice so a retried submit cannot sell twice.
String newSaleRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// The start of a sale: what this account may do, the store it sells from, and the scan.
class PartnerSellStartController extends ChangeNotifier {
  PartnerSellStartController({required this.repository});

  final PartnerSalesRepository repository;

  PartnerSellContext? sellContext;
  String? error;
  bool loading = true;
  bool scanning = false;
  String? storeId;
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      final c = await repository.context();
      sellContext = c;
      final active = c.activeStores;
      if (active.isNotEmpty && !active.any((s) => s.id == storeId)) storeId = active.first.id;
    } catch (e) {
      error = partnerSaleErrorText(e);
    }
    loading = false;
    _notify();
  }

  void selectStore(String id) {
    storeId = id;
    _notify();
  }

  /// Reads the member's code. Null when it failed ([error] says why).
  Future<PartnerMemberScan?> scan(String code) async {
    final store = storeId;
    final text = code.trim();
    if (store == null || text.isEmpty || scanning) return null;
    scanning = true;
    error = null;
    _notify();
    try {
      return await repository.scan(storeId: store, code: text);
    } catch (e) {
      error = partnerSaleErrorText(e);
      return null;
    } finally {
      scanning = false;
      _notify();
    }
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

/// Which of the store's products the seller is looking at.
enum PartnerProductFilter { all, requested, chosen }

/// One invoice for one scanned member: store products, with what the member put in the
/// cart already chosen, and free lines. Every amount the seller sees before confirming is
/// a display of the server's prices; the real amounts and points come back on the receipt.
class PartnerInvoiceController extends ChangeNotifier {
  PartnerInvoiceController({
    required this.repository,
    required this.scan,
    required this.canSellProducts,
    required this.canSellFree,
  });

  static const _maxQuantity = 1000;

  final PartnerSalesRepository repository;
  final PartnerMemberScan scan;
  final bool canSellProducts;
  final bool canSellFree;

  /// Created once: a retried submit returns the first sale instead of selling twice.
  final String requestId = newSaleRequestId();

  List<PartnerSellableProduct>? products;
  String? productsError;
  bool loadingProducts = false;
  final quantities = <String, int>{};
  final freeLines = <PartnerFreeLine>[];
  bool submitting = false;
  String? error;
  String query = '';
  PartnerProductFilter filter = PartnerProductFilter.all;
  bool _cartTaken = false;
  bool _disposed = false;

  Future<void> loadProducts() async {
    if (!canSellProducts) return;
    loadingProducts = true;
    productsError = null;
    _notify();
    try {
      products = await repository.products(scan.storeId);
      _takeCart();
    } catch (e) {
      productsError = partnerSaleErrorText(e);
    }
    loadingProducts = false;
    _notify();
  }

  /// Chooses what the member asked for, once: a reload keeps the seller's own changes.
  void _takeCart() {
    if (_cartTaken) return;
    _cartTaken = true;
    for (final line in scan.cart) {
      if (line.available && _offers(line.productId)) {
        quantities[line.productId] = line.quantity.clamp(1, _maxQuantity);
      }
    }
  }

  bool _offers(String productId) => (products ?? const <PartnerSellableProduct>[]).any((p) => p.id == productId);

  /// How many the member asked for; null for a product that was not in the cart.
  int? requested(String productId) {
    for (final line in scan.cart) {
      if (line.productId == productId && line.available) return line.quantity;
    }
    return null;
  }


  bool get hasRequested => scan.cart.isNotEmpty;

  /// What the seller sees: the products that match the search and the filter, what the
  /// member asked for first.
  List<PartnerSellableProduct> get visibleProducts {
    final words = _searchable(query).split(' ');
    final shown = [
      for (final p in products ?? const <PartnerSellableProduct>[])
        if (_matches(p) && words.every(_searchable(p.name).contains)) p,
    ];
    return [
      ...shown.where((p) => requested(p.id) != null),
      ...shown.where((p) => requested(p.id) == null),
    ];
  }

  bool _matches(PartnerSellableProduct p) => switch (filter) {
    PartnerProductFilter.all => true,
    PartnerProductFilter.requested => requested(p.id) != null,
    PartnerProductFilter.chosen => (quantities[p.id] ?? 0) > 0,
  };

  /// One spelling for what sellers type in different ways (hamza, taa marbuta, digits).
  static String _searchable(String text) =>
      PartnerProductPricing.normalizeDigits(normalizePartnerSearch(text)).replaceAll('\u0629', '\u0647');

  /// Searches the whole store: what is chosen already would hide what the seller looks for.
  void search(String text) {
    query = text;
    if (filter == PartnerProductFilter.chosen && text.trim().isNotEmpty) filter = PartnerProductFilter.all;
    _notify();
  }

  void show(PartnerProductFilter value) {
    filter = value;
    _notify();
  }

  /// Asked for, but not offered any more: shown to the seller, never sold.
  List<PartnerCartLine> get unavailable => products == null
      ? const []
      : [
          for (final line in scan.cart)
            if (!line.available || !_offers(line.productId)) line,
        ];

  /// The server allows a sale beyond the counted stock; the seller is warned.
  void change(PartnerSellableProduct product, int delta) {
    quantities[product.id] = ((quantities[product.id] ?? 0) + delta).clamp(0, _maxQuantity);
    error = null;
    _notify();
  }

  bool aboveStock(PartnerSellableProduct product) {
    final stock = product.stock;
    return stock != null && (quantities[product.id] ?? 0) > stock;
  }

  void addFreeLine(PartnerFreeLine line) {
    freeLines.add(line);
    error = null;
    _notify();
  }

  void removeFreeLine(int index) {
    freeLines.removeAt(index);
    error = null;
    _notify();
  }

  /// The products chosen for this invoice with their quantities.
  List<(PartnerSellableProduct, int)> get chosen => [
    for (final p in products ?? const <PartnerSellableProduct>[])
      if ((quantities[p.id] ?? 0) > 0) (p, quantities[p.id]!),
  ];

  /// The amount less the discount (the server's minimum when the line names none). Display only.
  int approxFreeNet(PartnerFreeLine line) {
    final percent = line.discountPercent ?? scan.minimumDiscountPercent;
    return (line.gross - line.gross * percent / 100).round();
  }

  /// What the server will charge the member, as far as the phone can show it: the sum of
  /// the server's member prices and of the free lines. Display only.
  int? get approxNet {
    final lines = chosen;
    if (lines.isEmpty && freeLines.isEmpty) return null;
    return lines.fold<int>(0, (s, l) => s + l.$1.memberPrice * l.$2) +
        freeLines.fold<int>(0, (s, l) => s + approxFreeNet(l));
  }

  /// How many pieces are on the invoice; a free line counts as one.
  int get pieces => chosen.fold<int>(0, (s, l) => s + l.$2) + freeLines.length;

  bool get canSubmit => !submitting && (chosen.isNotEmpty || freeLines.isNotEmpty);

  /// Sells. Returns the receipt, or null with [error] set.
  Future<PartnerSaleItem?> submit() async {
    if (!canSubmit) return null;
    submitting = true;
    error = null;
    _notify();
    try {
      return await repository.sellInvoice(
        requestId: requestId,
        scanId: scan.scanId,
        quantities: {for (final l in chosen) l.$1.id: l.$2},
        freeLines: List.of(freeLines),
      );
    } catch (e) {
      error = partnerSaleErrorText(e);
      return null;
    } finally {
      submitting = false;
      _notify();
    }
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
