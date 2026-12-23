import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_home_repository.dart';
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

enum PartnerInvoiceKind { products, free }

/// One invoice for one scanned member. Every amount the seller sees before confirming is
/// a display of the server's prices; the real amounts and points come back on the receipt.
class PartnerInvoiceController extends ChangeNotifier {
  PartnerInvoiceController({
    required this.repository,
    required this.scan,
    required this.canSellProducts,
    required this.canSellFree,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       kind = canSellProducts ? PartnerInvoiceKind.products : PartnerInvoiceKind.free,
       percentText = _plain(scan.minimumDiscountPercent) {
    _tick();
  }

  final PartnerSalesRepository repository;
  final PartnerMemberScan scan;
  final bool canSellProducts;
  final bool canSellFree;
  final DateTime Function() _clock;

  /// Created once: a retried submit returns the first sale instead of selling twice.
  final String requestId = newSaleRequestId();

  PartnerInvoiceKind kind;
  List<PartnerSellableProduct>? products;
  String? productsError;
  bool loadingProducts = false;
  final quantities = <String, int>{};
  String grossText = '';
  String percentText;
  String pointsText = '';
  bool submitting = false;
  String? error;
  Duration left = Duration.zero;
  bool _disposed = false;

  static String _plain(num v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

  bool get expired => left == Duration.zero;

  /// Called every second by the screen's timer.
  void tick() {
    _tick();
    _notify();
  }

  void _tick() {
    final d = scan.expiresAt.difference(_clock());
    left = d.isNegative ? Duration.zero : d;
  }

  Future<void> loadProducts() async {
    if (!canSellProducts) return;
    loadingProducts = true;
    productsError = null;
    _notify();
    try {
      products = await repository.products(scan.storeId);
    } catch (e) {
      productsError = partnerSaleErrorText(e);
    }
    loadingProducts = false;
    _notify();
  }

  void selectKind(PartnerInvoiceKind value) {
    kind = value;
    error = null;
    _notify();
  }

  void change(PartnerSellableProduct product, int delta) {
    final max = product.stock ?? 1000;
    quantities[product.id] = ((quantities[product.id] ?? 0) + delta).clamp(0, max);
    error = null;
    _notify();
  }

  void setGross(String v) {
    grossText = v;
    _notify();
  }

  void setPercent(String v) {
    percentText = v;
    _notify();
  }

  void setPoints(String v) {
    pointsText = v;
    _notify();
  }

  List<(PartnerSellableProduct, int)> get cart => [
    for (final p in products ?? const <PartnerSellableProduct>[])
      if ((quantities[p.id] ?? 0) > 0) (p, quantities[p.id]!),
  ];

  int? get gross => int.tryParse(grossText.trim());
  num? get percent => num.tryParse(percentText.trim().replaceAll(',', '.'));
  int? get points => pointsText.trim().isEmpty ? null : int.tryParse(pointsText.trim());

  /// What the server will charge the member, as far as the phone can show it: the sum of
  /// the server's member prices, or the amount less the typed percent. Display only.
  int? get approxNet {
    if (kind == PartnerInvoiceKind.products) {
      final lines = cart;
      return lines.isEmpty ? null : lines.fold<int>(0, (s, l) => s + l.$1.memberPrice * l.$2);
    }
    final g = gross, p = percent;
    if (g == null || g <= 0 || p == null || p < 0 || p > 100) return null;
    return (g - g * p / 100).round();
  }

  /// Why the free-sale fields cannot be sent yet, or null.
  bool get canSubmit {
    if (expired || submitting) return false;
    if (kind == PartnerInvoiceKind.products) return cart.isNotEmpty;
    final g = gross, p = percent;
    if (g == null || g <= 0 || p == null) return false;
    if (pointsText.trim().isNotEmpty && points == null) return false;
    return true;
  }

  /// Sells. Returns the receipt, or null with [error] set.
  Future<PartnerSaleItem?> submit() async {
    if (!canSubmit) return null;
    submitting = true;
    error = null;
    _notify();
    try {
      return kind == PartnerInvoiceKind.products
          ? await repository.sellProducts(
              requestId: requestId,
              scanId: scan.scanId,
              quantities: {for (final l in cart) l.$1.id: l.$2},
            )
          : await repository.sellFree(
              requestId: requestId,
              scanId: scan.scanId,
              gross: gross!,
              discountPercent: percent,
              points: points,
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
