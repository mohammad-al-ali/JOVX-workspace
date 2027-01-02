import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_sales_repository.dart';

/// A partner home repository that answers from memory.
class FakePartnerHome implements PartnerHomeRepository {
  FakePartnerHome({
    this.balance = 5000,
    this.lowThreshold = 200,
    this.recent = const <PartnerSaleItem>[],
    this.failWallet,
  });

  int balance;
  int lowThreshold;
  List<PartnerSaleItem> recent;
  Object? failWallet;
  final summaryCalls = <int>[];
  int salesPageCalls = 0;

  @override
  Future<PartnerHomeHeader> header() async =>
      const PartnerHomeHeader(partnerName: 'شريك التجربة', storeName: 'متجر التجربة', owner: true);

  @override
  Future<PartnerWalletBalance?> wallet() async {
    final f = failWallet;
    if (f != null) throw f;
    return PartnerWalletBalance(balance: balance, lowBalanceThreshold: lowThreshold);
  }

  @override
  Future<PartnerSalesSummary> summary({required int days}) async {
    summaryCalls.add(days);
    return PartnerSalesSummary(
      days: days,
      sales: 3 * days,
      customers: 2 * days,
      gross: 1000 * days,
      discount: 100 * days,
      net: 900 * days,
      points: 20 * days,
      daily: [
        for (var i = days - 1; i >= 0; i--)
          PartnerDailySales(day: DateTime(2026, 12, 20 - i), sales: i == 0 ? 3 : 0, net: i == 0 ? 900 : 0),
      ],
      topProducts: const [PartnerTopProduct(name: 'قهوة', quantity: 4, net: 800)],
    );
  }

  /// The period and status of every page that was asked for.
  final salesFilters = <(int?, PartnerSaleStatus?)>[];

  /// The fake knows no dates: it filters by status only and records the period.
  @override
  Future<List<PartnerSaleItem>> sales({
    required int offset,
    required int limit,
    int? days,
    PartnerSaleStatus? status,
  }) async {
    salesPageCalls++;
    salesFilters.add((days, status));
    final matching = status == null
        ? recent
        : recent.where((s) => s.cancelled == (status == PartnerSaleStatus.cancelled)).toList();
    return matching.skip(offset).take(limit).toList();
  }
}

/// A sales repository that records what was sent and answers from memory.
class FakePartnerSales implements PartnerSalesRepository {
  FakePartnerSales({this.scanError, this.sellError});

  Object? scanError;
  Object? sellError;
  final requests = <String>[];
  final sold = <Map<String, Object?>>[];

  PartnerSellContext sellContext = const PartnerSellContext(
    partnerName: 'شريك التجربة',
    partnerActive: true,
    minimumDiscountPercent: 5,
    stores: [PartnerSellStore(id: 's1', name: 'متجر التجربة', active: true)],
    canScan: true,
    canSellProducts: true,
    canSellFree: true,
  );

  @override
  Future<PartnerSellContext> context() async => sellContext;

  @override
  Future<PartnerMemberScan> scan({required String storeId, required String code}) async {
    final e = scanError;
    if (e != null) throw e;
    requests.add('scan:$storeId:$code');
    return PartnerMemberScan(
      scanId: 'scan-1',
      storeId: storeId,
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      memberName: 'عضو التجربة',
      memberNumber: 'M-100',
      maskedCard: '**** 1234',
      minimumDiscountPercent: 5,
      cart: cart,
    );
  }

  /// What the scanned member asked for.
  List<PartnerCartLine> cart = const [];

  @override
  Future<List<PartnerSellableProduct>> products(String storeId) async => const [
    PartnerSellableProduct(id: 'p1', name: 'قهوة', price: 1000, memberPrice: 900, points: 20, stock: 3, outOfStock: false),
    PartnerSellableProduct(id: 'p2', name: 'شاي', price: 500, memberPrice: 500, points: 10, stock: 0, outOfStock: true),
  ];

  PartnerSaleItem _receipt({int net = 900, int points = 20, bool free = false}) => PartnerSaleItem(
    id: 'sale-1',
    memberName: 'عضو التجربة',
    storeName: 'متجر التجربة',
    net: net,
    points: points,
    cancelled: false,
    createdAt: DateTime.utc(2026, 12, 20, 9),
    free: free,
  );

  @override
  Future<PartnerSaleItem> sellInvoice({
    required String requestId,
    required String scanId,
    required Map<String, int> quantities,
    Map<String, PartnerProductTerms> terms = const {},
    List<PartnerFreeLine> freeLines = const [],
  }) async {
    final e = sellError;
    if (e != null) throw e;
    sold.add({'requestId': requestId, 'scanId': scanId, 'quantities': quantities, 'terms': terms, 'freeLines': freeLines});
    return _receipt();
  }

  @override
  Future<PartnerSaleItem> receipt(String saleId) async => _receipt();

  @override
  Future<PartnerSaleItem> requestCancellation(String saleId, {String? reason}) async {
    requests.add('cancel:$saleId:${reason ?? ''}');
    return PartnerSaleItem(
      id: saleId,
      memberName: 'عضو التجربة',
      storeName: 'متجر التجربة',
      net: 900,
      points: 20,
      cancelled: false,
      createdAt: null,
      cancellation: PartnerCancellationState.pending,
    );
  }
}
