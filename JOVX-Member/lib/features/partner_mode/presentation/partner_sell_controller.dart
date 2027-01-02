import 'dart:async';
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

  /// The camera reads the card in front of it many times a second.
  static const restTime = Duration(seconds: 3);
  String? _last;
  DateTime? _restUntil;

  /// False for a code still in front of the camera after it was refused or used.
  bool takes(String code) {
    if (sellContext == null || scanning) return false;
    final until = _restUntil;
    return code.trim() != _last || until == null || DateTime.now().isAfter(until);
  }

  void rest() => _restUntil = DateTime.now().add(restTime);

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
    _last = text;
    _notify();
    try {
      return await repository.scan(storeId: store, code: text);
    } catch (e) {
      error = partnerSaleErrorText(e);
      rest();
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

/// One invoice for one scanned member: store products, with what the member put in the
/// cart already chosen, and free lines. Every amount the seller sees before confirming is
/// a display of the server's prices; the real amounts and points come back on the receipt.
class PartnerInvoiceController extends ChangeNotifier {
  PartnerInvoiceController({
    required this.repository,
    required this.scan,
    required this.canSellProducts,
    required this.canSellFree,
    this.pointsPercent,
  });

  static const _maxQuantity = 1000;

  /// A chosen product moves up only when the seller pauses, so a quick second press
  /// lands on the same product.
  static const arrangeDelay = Duration(milliseconds: 700);

  final PartnerSalesRepository repository;
  final PartnerMemberScan scan;
  final bool canSellProducts;
  final bool canSellFree;
  final num? pointsPercent;

  /// Created once: a retried submit returns the first sale instead of selling twice.
  final String requestId = newSaleRequestId();

  List<PartnerSellableProduct>? products;
  String? productsError;
  bool loadingProducts = false;
  final quantities = <String, int>{};

  /// By product id, where the seller changed the price or the points of one piece.
  final terms = <String, PartnerProductTerms>{};
  final freeLines = <PartnerFreeLine>[];
  bool submitting = false;
  String? error;
  String query = '';
  final _onTop = <String>[];
  Timer? _arranging;
  bool _cartTaken = false;

  /// The seller put or changed something here, so leaving would lose work.
  bool touched = false;
  bool _disposed = false;

  Future<void> loadProducts() async {
    if (!canSellProducts) return;
    loadingProducts = true;
    productsError = null;
    _notify();
    try {
      products = await repository.products(scan.storeId);
      _takeCart();
      arrange();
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

  /// One list: what is chosen on top, then the rest with what the member asked for first.
  List<PartnerSellableProduct> get visibleProducts {
    final words = _searchable(query).split(' ');
    final shown = [
      for (final p in products ?? const <PartnerSellableProduct>[])
        if (words.every(_searchable(p.name).contains)) p,
    ];
    return [
      for (final id in _onTop) ...shown.where((p) => p.id == id),
      for (final asked in const [true, false])
        ...shown.where((p) => !_onTop.contains(p.id) && (requested(p.id) != null) == asked),
    ];
  }

  /// Moves what was just chosen to the top, and what was emptied back to its place.
  void arrange() {
    _arranging?.cancel();
    _arranging = null;
    _onTop
      ..removeWhere((id) => (quantities[id] ?? 0) == 0)
      ..addAll([
        for (final (p, _) in chosen)
          if (!_onTop.contains(p.id)) p.id,
      ]);
    _notify();
  }

  /// One spelling for what sellers type in different ways (hamza, taa marbuta, digits).
  static String _searchable(String text) =>
      PartnerProductPricing.normalizeDigits(normalizePartnerSearch(text)).replaceAll('\u0629', '\u0647');

  void search(String text) {
    query = text;
    arrange();
  }

  /// Asked for, but not offered any more: shown to the seller, never sold.
  List<PartnerCartLine> get unavailable => products == null
      ? const []
      : [
          for (final line in scan.cart)
            if (!line.available || !_offers(line.productId)) line,
        ];

  /// The server allows a sale beyond the counted stock; the seller is warned.
  void change(PartnerSellableProduct product, int delta) => setQuantity(product, (quantities[product.id] ?? 0) + delta);

  void setQuantity(PartnerSellableProduct product, int quantity) {
    if (_disposed || submitting) return;
    quantities[product.id] = quantity.clamp(0, _maxQuantity);
    // Chosen again later, a product starts from its own price.
    if (quantity <= 0) terms.remove(product.id);
    touched = true;
    error = null;
    _arranging?.cancel();
    _arranging = Timer(arrangeDelay, arrange);
    _notify();
  }

  /// Changing a price is the right to sell a free amount, as the server checks it.
  bool get canEditPrices => canSellFree;

  int priceOf(PartnerSellableProduct product) => terms[product.id]?.memberPrice ?? product.memberPrice;

  int pointsOf(PartnerSellableProduct product) => terms[product.id]?.points ?? product.points;

  /// Null puts the product's own price and points back.
  void setTerms(PartnerSellableProduct product, PartnerProductTerms? changed) {
    if (_disposed || submitting) return;
    final own = changed == null || changed.memberPrice == product.memberPrice && changed.points == product.points;
    own ? terms.remove(product.id) : terms[product.id] = changed;
    touched = true;
    error = null;
    _notify();
  }

  bool aboveStock(PartnerSellableProduct product) {
    final stock = product.stock;
    return stock != null && (quantities[product.id] ?? 0) > stock;
  }

  void addFreeLine(PartnerFreeLine line) {
    if (_disposed || submitting) return;
    freeLines.add(line);
    touched = true;
    error = null;
    _notify();
  }

  void replaceFreeLine(int index, PartnerFreeLine line) {
    if (_disposed || submitting || index >= freeLines.length) return;
    freeLines[index] = line;
    touched = true;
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

  /// The amount less the discount (the agreed one when the line names none). Display only.
  int approxFreeNet(PartnerFreeLine line) {
    final percent = line.discountPercent ?? scan.minimumDiscountPercent;
    return (line.gross - line.gross * percent / 100).round();
  }

  /// The points the server gives when the seller types none. Display only; null when the
  /// partner's rate is not known.
  int? agreedPoints(int gross) {
    final percent = pointsPercent;
    return percent == null ? null : (gross * percent / 100).round();
  }

  int? approxFreePoints(PartnerFreeLine line) => line.points ?? agreedPoints(line.gross);

  /// What the server will charge the member, as far as the phone can show it: the sum of
  /// the server's member prices and of the free lines. Display only.
  int? get approxNet {
    final lines = chosen;
    if (lines.isEmpty && freeLines.isEmpty) return null;
    return lines.fold<int>(0, (s, l) => s + priceOf(l.$1) * l.$2) +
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
        terms: Map.of(terms),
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
    _arranging?.cancel();
    _disposed = true;
    super.dispose();
  }
}
